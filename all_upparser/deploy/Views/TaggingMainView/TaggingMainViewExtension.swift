//
//  MainTaggingViewExtension.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI


extension TaggingMainView{
    // MARK: calculated properties
    
    var bigButtonColor: Color {
        if model.pipelineCache.isLive{
            return buttonColor1
        } else {
            return buttonColor2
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
    
    
    func runPretaskOperations(taggingInProgress: Binding<Bool>,
                              isFirstRun: Binding<Bool>){
        if !isFirstRun.wrappedValue {
            model.myConfig.runResetters()
        } else {
            isFirstRun.wrappedValue = false
        }
        
        taggingInProgress.wrappedValue = true
        interruptSignalled = false
        
        model.myConfig.parsingConfig.verbosity = .level2
        model.myConfig.progressConfig.hasStarted = true
        
        if model.currentMode == ParsingType.single {
            model.myConfig.parsingConfig.pipelineRequests =  [PipelineBuildRequest(
                languageCode: model.myConfig.parsingConfig.selectedLanguage,
                base: model.myConfig.parsingConfig.modelArchitecture,
                treebank: model.myConfig.parsingConfig.selectedTreebank
            )]
        }
        
    }
    
    func startProcessingNewRequest(pipelineRequest: PipelineBuildRequest) -> String {
        
        let currentKey = pipelineRequest.makePipeReqKey()
        
        model.myConfig.progressConfig.processingStatus = .inprogress
        model.myConfig.viewSettings.showLoadProgress = true
        model.myConfig.viewSettings.showProcessingProgress = false
        
        model.myConfig.parsingConfig.key = currentKey
        model.myConfig.outputData.safeHeaderAttribs = XMLMakingWorkflow
            .makeSafeHeaderAttribs(
                myConfig: model.myConfig,
                pipelineRequest: pipelineRequest,
                fileContainerModel: model.fileContainerModel
            )
        return currentKey
    }

    
    func retokeniseOnRequest(pipeline: PipelineHelper, taggingInProgress: Binding<Bool>) throws -> RetokHelper? {
        var allSentences: [HashableSentence]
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
            return RetokHelper(
                allSents: allSentences,
                currentStatus: currentStatus)
        } else {
            return nil
        }
    }
    
    func resentenciseOnRequest(allSentences: [HashableSentence]) throws -> String {
        //MARK: run resentenciser on request
        if ![InputFileType.txt, InputFileType.manual].contains(model.myConfig.inputConfig.inputFileType) && model.myConfig.parsingConfig.runResentenciser{
            
            model.myConfig.inputData.resentencizerOutputStrings = try SentencizationWorkflow.desentenciseAndResentencise(
                sentsToDiscard: allSentences,
                myConfig: model.myConfig
            )
            model.myConfig.parsingConfig.runRetokeniser = true
            return "resentencised"
        } else {
            return "don't need to resent"
        }
    }

    
    func runTaggingOuterCatch(error: Error){
        model.myConfig.progressConfig.processingStatus = .failed
        model.myConfig.viewSettings.showProcessingProgress = false
        model.myConfig.progressConfig.handlePipelineErrorAlerts(error: error)
    }
    
    
    func runTaggingSuccessPostprocessing(taggingInProgress: Binding<Bool>, pipeline: PipelineHelper) throws {
        taggingInProgress.wrappedValue = false
        model.myConfig.progressConfig.processingStatus = .success
        guard let runOutput = model.runOutput else { throw PipelineError.ProcessingError.noRunOutput }
        model.allRunOutputs.append(runOutput)
        loadedPipelines.append(pipeline)
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("allRunOutputs length == \(model.allRunOutputs.count)")
        }
    }
    
    func runTaggingSuccessPreMainActorProcessing(pipelineRequest: PipelineBuildRequest ) throws{
        model.myConfig.progressConfig.exitCondition = interruptSignalled ? "Interrup requested" : "ProcessingComplete"
        //MARK: print
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("exit condition == \(model.myConfig.progressConfig.exitCondition)")
        }
        try PrintWorkflow.dumpDetailsForRunExplicit(myConfig: model.myConfig, taggingInProgress: $taggingInProgress)
        model.runOutput = PostPipelineWorkflow.makeTidyRunOutput(myConfig: model.myConfig, pipelineRequest: pipelineRequest, model: model)
    }
    func sentenceTaggingMainActorSuccess(){
        model.myConfig.progressConfig.processedCount += 1
        model.myConfig.progressConfig.appleProgress.completedUnitCount = Int64(model.myConfig.progressConfig.processedCount)
    }
    
    func processOneSentence(sentence: HashableSentence, sentCount: Int, interruptSignalled: Bool, pipeline: PipelineHelper, pipelineRequest: PipelineBuildRequest) throws -> String{
        print(sentCount)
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
            
            if let success =  sentResult { model.processSentsFromPipeline(sentResult: success ) }
            return currentStatus
        } else {
            return "Interrupt signalled"
        }
    }
    func prepareMainSequenceMainActorPrep(allSentences: [HashableSentence]){
        model.myConfig.progressConfig.totalCount = allSentences.count
        model.myConfig.progressConfig.appleProgress = Progress(totalUnitCount: Int64(max(allSentences.count, 1)))
        model.myConfig.progressConfig.startTime = Date()
    }

    func getNLTagRunner(allSentences: [HashableSentence])-> String {
        // optional chunk to test build-in NL parsing, send POS, lemmas to cols 8,9
//                        currentStatus = "getting NL Tags"
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            var nlInputTexts: [String] = []
            for sent in allSentences{
                nlInputTexts.append(sent.tokens.joined(separator: " "))
            }
            for chunk in nlInputTexts{
                let _ = getNLTags(text: chunk)
            }
        }
        return "Got NL tags"
    }

    func verifySentIngest(allSentences: [HashableSentence], taggingInProgress: Binding<Bool>) throws {
        guard !allSentences.isEmpty else {
            taggingInProgress.wrappedValue = false
            model.myConfig.viewSettings.showProcessingProgress = false
            model.myConfig.progressConfig.processingStatus = .failed
            print("noSentencesLoaded case 1158")
            throw PipelineError.IngestionError.noSentencesLoaded
        }
    }

    func ingestSentences(allSentences: [HashableSentence], pipeline: PipelineHelper) throws  -> [HashableSentence] {
        var allSentInternal: [HashableSentence]
        model.myConfig.viewSettings.showProcessingProgress = true
        if allSentences == [] && model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("all sents empty, so loading, current mode ==  \(model.myConfig.parsingConfig.parsingType)")
            // && model.myConfig.parsingConfig.parsingType != ParsingType.multi
            allSentInternal = try SentencizationWorkflow.ingestSentences(currentStatus: currentStatus, myConfig: model.myConfig, pipeline: pipeline)
            return allSentInternal
        } else {
            print("using previous value of allsents")
            return allSentences
        }
    }
    
    func propagatePipelineDetails(loadedPipeline: PipelineHelper){
        if let subAwarePipeline = loadedPipeline as? SubtokenAwarePipelineHelper {
            model.myConfig.outputData.safeHeaderAttribs.maxSeqLen = String(subAwarePipeline.seqLen)
            model.myConfig.parsingConfig.maxSeqLen = subAwarePipeline.seqLen
            if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                print("maxSeqLen = \(subAwarePipeline.seqLen) @ 232")
            }
        }
        model.myConfig.parsingConfig.maxWords = loadedPipeline.maxWords
        model.myConfig.outputData.safeHeaderAttribs.maxWords = String(loadedPipeline.maxWords)
        currentPipelineLoaded = true
        currentPipelineDesc = model.myConfig.parsingConfig.describePipeline(pipepline: loadedPipeline)
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            print(model.myConfig.parsingConfig.describePipeline(pipepline: loadedPipeline))
            print("Pipelinemax_words = \(loadedPipeline.maxWords) @ 228")
        }

    }
    // MARK: tagging :
    /// actually do tagging here
    func runTagging(
        taggingInProgress: Binding<Bool>,
        isFirstRun: Binding<Bool>,
    ) {
        // MARK: parameters, initialisations for task
        @Bindable var model = model
        let pipelineCache: PipelineCache = model.pipelineCache
        var requestedOffset: Int = model.requestedOffset
        runPretaskOperations(taggingInProgress: $taggingInProgress, isFirstRun: $isFirstRun)
        
        Task {
            do {
                var allSentences: [HashableSentence] = []
                for pipelineRequest in model.myConfig.parsingConfig.pipelineRequests {
                    let currentKey = startProcessingNewRequest(pipelineRequest: pipelineRequest)
                    
                    var pipeline: any PipelineHelper
                    defer { model.myConfig.viewSettings.showLoadProgress = false }
                    do {
                        model.myConfig.outputData.outSents = []
                        if model.currentMode != .multi, let cachedPipeline = pipelineCache.lookup(currentKey) {
                            pipeline = cachedPipeline
                        } else {
                            
                            print("requesting \(pipelineRequest.describePipeline())")
                            let loadedPipeline = try await model.callPipelineLoader(for : pipelineRequest)
                            //MARK: set pipeline maxwords, seqlen
                            propagatePipelineDetails(loadedPipeline: loadedPipeline)
                            requestedOffset = 0 // reset offset to 0 if not using previous model to avoid partial processing
                            pipeline = loadedPipeline
                            pipelineCache.store(pipeline, key: currentKey)
                        }
                    } catch let loadingError as PipelineError.LoadingError {
                        handlePELoadingError(PELoadError: loadingError)
                        throw loadingError
                    } catch {
                        handleOtherPipelineLoadError(error: error)
                        throw PipelineError.ConfigurationError.notReadyToSendToRunner
                    }
                    if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print(currentStatus) }
                    
                    //MARK: INGEST SENTS, trim to custom offset or 0 :: dropfirst 0 doesn't drop the 0th item in array
                    allSentences = try ingestSentences(allSentences: allSentences, pipeline: pipeline)
                    
                    allSentences = Array(allSentences.dropFirst(max(0, requestedOffset)))

                    try verifySentIngest(allSentences: allSentences, taggingInProgress: $taggingInProgress)

                    currentStatus = try resentenciseOnRequest(allSentences: allSentences)
                    if let retokOutput = try retokeniseOnRequest(pipeline: pipeline, taggingInProgress:$taggingInProgress){
                        allSentences = retokOutput.allSents
                        currentStatus = retokOutput.currentStatus
                    }

                    currentStatus = getNLTagRunner(allSentences: allSentences)
                    
                    await MainActor.run { prepareMainSequenceMainActorPrep(allSentences: allSentences) }
                    // MARK: Step 2: pass prepared data to parsing pipeline
#if DEBUG
                    if runfive {
                        allSentences = allSentences.count > 5 ? Array(allSentences.prefix(5)) : allSentences}
#endif
                    for sentence in allSentences {
                        currentStatus = try processOneSentence(sentence: sentence, sentCount: allSentences.count, interruptSignalled: interruptSignalled, pipeline: pipeline, pipelineRequest: pipelineRequest)
                        await MainActor.run {  sentenceTaggingMainActorSuccess() }

                    }
                    try runTaggingSuccessPreMainActorProcessing(pipelineRequest: pipelineRequest )
                    
                    try await MainActor.run {
                        currentStatus = "Done"
                        try runTaggingSuccessPostprocessing(taggingInProgress: $taggingInProgress, pipeline: pipeline)
                    }
                }
            } catch {
                runTaggingOuterCatch(error: error)
            }
            await MainActor.run { taggingInProgress.wrappedValue = false }
        }
    }
    
}

struct RetokHelper{
    let allSents: [HashableSentence]
    let currentStatus: String
}
