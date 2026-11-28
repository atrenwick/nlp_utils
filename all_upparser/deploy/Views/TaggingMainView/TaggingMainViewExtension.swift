//
//  MainTaggingViewExtension.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

extension TaggingMainView{
    // MARK: calculated properties
    var unreadCount: Int {
        model.allRunOutputs.reduce(0) { $1.runMetas.unread ? $0 + 1 : $0 }
    }
    
    var bigButtonColor: Color {
        if model.pipelineCache.isLive{
            return buttonColor1
        } else {
            return buttonColor2
        }
    }
    
    var previousRun: [RunOutput] {
        if model.allRunOutputs.count == 0 {
            return []
        } else if model.allRunOutputs.count == 1 {
            return model.allRunOutputs
        } else {
            let sorted = model.allRunOutputs.sorted {$0.runMetas.safeHeaderAttribs.taggingDate < $1.runMetas.safeHeaderAttribs.taggingDate}
            if let mostRecent = sorted.last{
                return [mostRecent]
            } else {
                return []
            }
        }
    }
    var previousResumable: Bool{
        if previousRun.count >= 1  && previousRun[0].runMetas.processingStatus.interruptRequested == "True" {
            return true
        } else {
            return false
        }
    }
    
    var loadTotal: Int {
        if model.myConfig.parsingConfig.modelArchitecture == .distilbert {
            return 4
        } else {
            return 10
        }
    }
    
    /// 1. Array of missing configuration items
    var missingReqs: [String] {
        var missing: [String] = []
        // Rule 1: Check input file exists in sandbox
        if model.fileContainerModel.localSandboxFileURL == nil && model.myConfig.inputConfig.inputFileType != .manual{
            missing.append("Input File")
        }
        let ext = model.fileContainerModel.localSandboxFileURL?.pathExtension ?? "nil"
        if  model.myConfig.inputConfig.inputFileType.allowedReadExt.contains(ext) == false  && model.myConfig.inputConfig.inputFileType != .manual {
            missing.append("extension-InputType Mismatch")
        }
        if model.myConfig.inputConfig.inputFileType == .manual && model.myConfig.inputData.builtSents.count == 0 {
            missing.append("No built sents found")
        }
        if model.myConfig.exportConfig.fileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append("Output Filename")
        }
        if model.myConfig.exportConfig.targetFolderURL == nil { // and in sandbox || has auth.
            missing.append("Export Directory")
        }
        return missing
    }
    
    var isPipelineReady: Bool { return missingReqs.isEmpty }
    
    var missingReqsMessage: String {
        guard !missingReqs.isEmpty else { return "" }
        if missingReqs.count == 1 {
            return "Set: \(missingReqs[0])"
        } else {
            return "Missing required settings: \(missingReqs.joined(separator: ", "))"
        }
    }
    
    //MARK: functions
    func loadButtonColours(){
        if let saved = try? JSONDecoder().decode(StoredColor.self, from: buttonColor1DefaultData){
            buttonColor1 = saved.color
        }
        if let saved = try? JSONDecoder().decode(StoredColor.self, from: buttonColor2DefaultData){
            buttonColor2 = saved.color
        }
    }
    
    func processSentsFromPipeline(sentResult: OnSentResult)   {
        switch sentResult.resultType {
            case .success:
                print("successful parse, adding to model.myconfig.outputdata.outsents")
                model.myConfig.outputData.outSents.append(
                    PostPipelineWorkflow.postprocessSentence(sentence: sentResult.sentence, parsedTokens: sentResult.decoded)
                )
            default:
                model.myConfig.outputData.outErrors.append(PostPipelineWorkflow.postprocessErrorSent(sentResult: sentResult))
                print("error handled")
        }
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print("awaitng mainactor line 237") }
    }
    
    func callPipelineLoader(for pipelineRequest: PipelineBuildRequest) async throws -> PipelineHelper {
        let pipeline: PipelineHelper
        isLoading = true
        
        // runs on every exit, including throws
        defer { isLoading = false }
        do {
            switch pipelineRequest.base {
                case .camembert, .camembertav2, .roberta, .distilbert:
                    print("case bert")
                    let loader = BERTlikePipelineLoader()
                    pipeline = try await loader.loadBERTlikePipeline(myConfig: model.myConfig, pipelineBuildRequest: pipelineRequest) { step, message in
                        loadedCount = step
                        loadStatus = message
                    }
                case .rnn:
                    print("case rnn")
                    let loader = RNNPipelineLoader()
                    pipeline = try await loader.loadRNNpipeline(myConfig: model.myConfig, pipelineBuildRequest: pipelineRequest) { step, message in
                        loadedCount = step
                        loadStatus = message
                    }
                case .cnnBiLSTM:
                    print("case cnn")
                    let loader = CNNBiLSTMPipelineLoader()
                    pipeline = try await loader.loadCNNBiLSTMpipe(myConfig: model.myConfig, pipelineBuildRequest: pipelineRequest) { step, message in
                        loadedCount = step
                        loadStatus = message
                    }
            }
        } catch {
            if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline: \(error)") }
            model.myConfig.viewSettings.showLoadProgress = false
            model.myConfig.progressConfig.processingStatus = .failed
            throw error                       // the original, specific error
        }
        return pipeline
    }
    
    func describePipeline(pipepline: PipelineHelper, myConfig: TaggerConfig) -> PipelineDesc{
        var llm: String
        var tok: String
        switch myConfig.parsingConfig.modelArchitecture{
            case .rnn:
                tok = "Manual"
                llm = "NA"
            case .camembert:
                tok = "SPiece"
                llm = "CamemBERT"
            case .camembertav2:
                tok = "WPiece"
                llm = "CamemBERTv2"
            case .roberta:
                tok = "SPiece"
                llm = "XLM-roBERTa"
            case .cnnBiLSTM:
                tok = "Manual"
                llm = "---"
            case .distilbert:
                tok = "WPiece"
                llm = "DistilBERT"
        }
        
        return PipelineDesc(tb: myConfig.parsingConfig.selectedTreebank.shortTidy,
                            lang: myConfig.parsingConfig.selectedLanguage.displayName,
                            tok: tok,
                            llm: llm
        )
    }
    func makePipeKey(myConfig: TaggerConfig) -> String {
        return [myConfig.parsingConfig.modelArchitecture.keyChunk, myConfig.parsingConfig.selectedLanguage.keyChunk, myConfig.parsingConfig.selectedTreebank.keyChunk].joined(separator: "-")
    }
    
    // MARK: tagging :
    /// actually do tagging here
    func runTagging(
        taggingInProgress: Binding<Bool>,
        isFirstRun: Binding<Bool>,
    ) {
        // MARK: parameters, initialisations for task
        @Bindable var model = model
        if !isFirstRun.wrappedValue {
            model.myConfig.runResetters()
        } else {
            isFirstRun.wrappedValue = false
        }
        
        let pipelineCache: PipelineCache = model.pipelineCache
        var requestedOffset: Int = model.requestedOffset
        model.myConfig.parsingConfig.verbosity = .level2
        model.myConfig.progressConfig.hasStarted = true
        taggingInProgress.wrappedValue = true
        interruptSignalled = false
        
        if model.currentMode == ParsingType.single {
            model.myConfig.parsingConfig.pipelineRequests =  [PipelineBuildRequest(
                languageCode: model.myConfig.parsingConfig.selectedLanguage,
                base: model.myConfig.parsingConfig.modelArchitecture,
                treebank: model.myConfig.parsingConfig.selectedTreebank
            )]
        }
        
        Task {
            do {
                var allSentences: [HashableSentence] = []
                for pipelineRequest in model.myConfig.parsingConfig.pipelineRequests {
                    model.myConfig.progressConfig.processingStatus = .inprogress
                    model.myConfig.viewSettings.showLoadProgress = true
                    model.myConfig.viewSettings.showProcessingProgress = false
                    
                    let currentKey: String = pipelineRequest.makePipeReqKey()
                    model.myConfig.parsingConfig.key = currentKey
                    model.myConfig.outputData.safeHeaderAttribs = XMLMakingWorkflow
                        .makeSafeHeaderAttribs(
                            myConfig: model.myConfig,
                            pipelineRequest: pipelineRequest,
                            fileContainerModel: model.fileContainerModel
                        )
                    
                    var pipeline: any PipelineHelper
                    defer { model.myConfig.viewSettings.showLoadProgress = false }
                    do {
                        model.myConfig.outputData.outSents = []
                        if model.currentMode != .multi, let cachedPipeline = pipelineCache.lookup(currentKey) {
                            pipeline = cachedPipeline
                        } else {
                            
                            print("requesting \(pipelineRequest.describePipeline())")
                            let loadedPipeline = try await callPipelineLoader(for : pipelineRequest)
                            requestedOffset = 0 // reset offset to 0 if not using previous model to avoid partial processing
                            if let subAwarePipeline = loadedPipeline as? SubtokenAwarePipelineHelper {
                                model.myConfig.outputData.safeHeaderAttribs.maxSeqLen = String(subAwarePipeline.seqLen)
                                model.myConfig.parsingConfig.maxSeqLen = subAwarePipeline.seqLen
                                if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print("maxSeqLen = \(subAwarePipeline.seqLen) @ 232")}
                            }
                            model.myConfig.parsingConfig.maxWords = loadedPipeline.maxWords
                            model.myConfig.outputData.safeHeaderAttribs.maxWords = String(loadedPipeline.maxWords)
                            currentPipelineLoaded = true
                            currentPipelineDesc = describePipeline(pipepline: loadedPipeline, myConfig: model.myConfig)
                            
                            //MARK: set pipeline maxwords, seqlen
                            pipeline = loadedPipeline
                            pipelineCache.store(pipeline, key: currentKey)
                            if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                                print(describePipeline(pipepline: pipeline, myConfig: model.myConfig))
                                print("Pipelinemax_words = \(loadedPipeline.maxWords) @ 228")
                            }
                        }
                    } catch let loadingError as PipelineError.LoadingError {
                        if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline: \(loadingError)") }
                        currentStatus = "Error loading pipeline."
                        model.myConfig.progressConfig.processingStatus = .failed
                        throw loadingError
                    } catch {
                        if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline funct internal 1074: \(error)") }
                        currentStatus = "Error loading pipeline."
                        model.myConfig.progressConfig.processingStatus = .failed
                        throw PipelineError.ConfigurationError.notReadyToSendToRunner
                    }
                    if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print(currentStatus) }
                    
                    //MARK: INGEST SENTS, trim to custom offset or 0 :: dropfirst 0 doesn't drop the 0th item in array
                    model.myConfig.viewSettings.showProcessingProgress = true
                    if allSentences == [] && model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                        print("all sents empty, so loading, current mode ==  \(model.myConfig.parsingConfig.parsingType)")
                        // && model.myConfig.parsingConfig.parsingType != ParsingType.multi
                        allSentences = try SentencizationWorkflow.ingestSentences(currentStatus: currentStatus, myConfig: model.myConfig, pipeline: pipeline)
                    } else {
                        print("using previous value of allsents")
                    }
                    allSentences = Array(allSentences.dropFirst(max(0, requestedOffset)))
                    
                    guard !allSentences.isEmpty else {
                        taggingInProgress.wrappedValue = false
                        model.myConfig.viewSettings.showProcessingProgress = false
                        model.myConfig.progressConfig.processingStatus = .failed
                        print("noSentencesLoaded case 1158")
                        throw PipelineError.IngestionError.noSentencesLoaded
                    }
                    
                    //MARK: run resentenciser on request
                    if ![InputFileType.txt, InputFileType.manual].contains(model.myConfig.inputConfig.inputFileType) && model.myConfig.parsingConfig.runResentenciser{
                        currentStatus = "Resentencizing"
                        model.myConfig.inputData.resentencizerOutputStrings = try SentencizationWorkflow.desentenciseAndResentencise(
                            sentsToDiscard: allSentences,
                            myConfig: model.myConfig
                        )
                        model.myConfig.parsingConfig.runRetokeniser = true
                    }
                    
                    //MARK: run retokeniser if required/requested
                    if model.myConfig.inputConfig.inputFileType != .txt && model.myConfig.parsingConfig.runRetokeniser && [TokenizingMethod.nltokeniser, TokenizingMethod.trained].contains(model.myConfig.parsingConfig.tokenizingMethod) {
                        currentStatus = "retokenizing"
                        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                            print("Retokenising")
                        }
                        allSentences = try SentencizationWorkflow.retokenisationEncapsulator(
                            myConfig: model.myConfig,
                            pipeline: pipeline,
                            taggingInProgress: taggingInProgress
                        )
                    }
                    
                    // optional chunk to test build-in NL parsing, send POS, lemmas to cols 8,9
                    currentStatus = "getting NL Tags"
                    if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                        var nlInputTexts: [String] = []
                        for sent in allSentences{
                            nlInputTexts.append(sent.tokens.joined(separator: " "))
                        }
                        for chunk in nlInputTexts{
                            let _ = getNLTags(text: chunk)
                        }
                    }
                    
                    await MainActor.run {
                        model.myConfig.progressConfig.totalCount = allSentences.count
                        model.myConfig.progressConfig.appleProgress = Progress(totalUnitCount: Int64(max(allSentences.count, 1)))
                        model.myConfig.progressConfig.startTime = Date()
                    }
                    
                    // MARK: Step 2: pass prepared data to parsing pipeline
#if DEBUG
                    if runfive {
                        allSentences = allSentences.count > 5 ? Array(allSentences.prefix(5)) : allSentences}
#endif
                    for sentence in allSentences {
                        print((allSentences).count)
                        if !interruptSignalled{
                            //                        if model.myConfig.parsingConfig.runExplicit { print("processing line 232") }
                            currentStatus = "Ready to tag"
                            var sentResult: OnSentResult?
                            if let bertDerivedPipe = pipeline as? BERTderivedPipelineHelper{
                                sentResult = try bertDerivedPipe.runOnSentence(sentence, myConfig: model.myConfig, pipelineRequest: pipelineRequest)
                            } else if let cnnPipeline = pipeline as? CNNBiLSTMPipeline {
                                sentResult =  cnnPipeline.runOnSentence(sentence, myConfig: model.myConfig)
                            } else {
                                if let rnnPipeline = pipeline as? RNNPipeline {
                                    sentResult = rnnPipeline.runOnSentence(sentence, myConfig: model.myConfig)
                                }
                            }
                            if let success =  sentResult { processSentsFromPipeline(sentResult: success ) }
                            await MainActor.run {
                                model.myConfig.progressConfig.processedCount += 1
                                model.myConfig.progressConfig.appleProgress.completedUnitCount = Int64(model.myConfig.progressConfig.processedCount)
                            }
                        }
                    }
                    model.myConfig.progressConfig.exitCondition = interruptSignalled ? "Interrup requested" : "ProcessingComplete"
                    
                    //MARK: print
                    if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                        print("exit condition == \(model.myConfig.progressConfig.exitCondition)")
                    }
                    try PrintWorkflow.dumpDetailsForRunExplicit(myConfig: model.myConfig, taggingInProgress: $taggingInProgress)
                    model.runOutput = PostPipelineWorkflow.makeTidyRunOutput(myConfig: model.myConfig, pipelineRequest: pipelineRequest, model: model)
                    
                    try await MainActor.run {
                        taggingInProgress.wrappedValue = false
                        currentStatus = "Done"
                        model.myConfig.progressConfig.processingStatus = .success
                        guard let runOutput = model.runOutput else { throw PipelineError.ProcessingError.noRunOutput }
                        model.allRunOutputs.append(runOutput)
                        loadedPipelines.append(pipeline)
                        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                            print("allRunOutputs length == \(model.allRunOutputs.count)")
                        }
                    }
                }
            } catch {
                model.myConfig.progressConfig.processingStatus = .failed
                model.myConfig.viewSettings.showProcessingProgress = false
                handlePipelineErrorAlerts(error: error)
            }
            await MainActor.run {
                taggingInProgress.wrappedValue = false
            }
        }
    }
    
    func handlePipelineErrorAlerts(error: Error){
        print(type(of: error))
        switch error {
            case let tokPieceError as PipelineError.TokPieceError:
                model.myConfig.progressConfig.alertMessage = tokPieceError.errorDescription ?? "Unknown TokPieceError "
            case let sentencePieceTokenizerError as PipelineError.SentencePieceTokenizerError:
                model.myConfig.progressConfig.alertMessage = sentencePieceTokenizerError.errorDescription ?? "Unknown SentencePieceTokenizerError"
            case let configurationError as PipelineError.ConfigurationError:
                model.myConfig.progressConfig.alertMessage = configurationError.errorDescription ?? "Unknown ConfigurationError"
            case let loadingError as PipelineError.LoadingError:
                model.myConfig.progressConfig.alertMessage = loadingError.errorDescription ?? "Unknown LoadingError"
            case let ingestionError as PipelineError.IngestionError:
                model.myConfig.progressConfig.alertMessage = ingestionError.errorDescription ?? "Unknown IngestionError"
            case let processingError as PipelineError.ProcessingError:
                model.myConfig.progressConfig.alertMessage = processingError.errorDescription ?? "Unknown ProcessingError"
            case let exportError as PipelineError.ExportError:
                model.myConfig.progressConfig.alertMessage = exportError.errorDescription ?? "Unknown ExportError"
            case let genericError as PipelineError.GenericError:
                model.myConfig.progressConfig.alertMessage = genericError.errorDescription ?? "Unknown GenericError"
            case let nsError as NSError where nsError.domain == XMLParser.errorDomain:
                model.myConfig.progressConfig.alertMessage = "XML Parsing error : No valid XML to parse"
            default:
                model.myConfig.progressConfig.alertMessage = error.localizedDescription
        }
    }
}
