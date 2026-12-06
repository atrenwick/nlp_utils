//
//  MainTaggingViewExtension.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI
@Observable
class MainViewParams {
    var isLoading: Bool = false
    var loadedCount: Int = 1
    var loadStatus: String = ""
    var taggingInProgress: Bool = false
    var isFirstRun: Bool = true
    var currentStatus: String = ""
    var currentPipelineLoaded: Bool = false
    var currentPipelineDesc: PipelineDesc?
    var showInterruptButton: Bool = false
    var interruptSignalled: Bool = false
    var loadedPipelines: [PipelineHelper] = [ ]
    var buttonColor1: Color = .yellow
    var buttonColor2: Color = .orange
    var runfive: Bool = false
}


protocol MainTagProcessHelper{
    var model: AppModel {get}
    var mainViewParams: MainViewParams { get }
}

extension MainTagProcessHelper{
    // MARK: calculated properties
    
    var bigButtonColor: Color {
        if model.pipelineCache.isLive{
            return mainViewParams.buttonColor1
        } else {
            return mainViewParams.buttonColor2
        }
    }
    //MARK: functions
    func loadButtonColours(){
        @AppStorage("buttonColor1Default") var buttonColor1DefaultData = Data()
        @AppStorage("buttonColor2Default") var buttonColor2DefaultData = Data()

        if let saved = try? JSONDecoder().decode(StoredColor.self, from: buttonColor1DefaultData){
            mainViewParams.buttonColor1 = saved.color
        }
        if let saved = try? JSONDecoder().decode(StoredColor.self, from: buttonColor2DefaultData){
            mainViewParams.buttonColor2 = saved.color
        }
    }
    
    func runPostPipelineLoadActions(loadedPipeline: PipelineHelper, currentKey: String)-> PipelineHelper{
        let pipeline: any PipelineHelper
        propagatePipelineDetails(loadedPipeline: loadedPipeline)
        mainViewParams.currentPipelineLoaded = true
        mainViewParams.currentPipelineDesc = model.myConfig.parsingConfig.describePipeline(pipepline: loadedPipeline)
        model.requestedOffset = 0 // reset offset to 0 if not using previous model to avoid partial processing
        pipeline = loadedPipeline
        model.pipelineCache.store(pipeline, key: currentKey)
        return pipeline
        }
    
    func loadPipeMainBranch(pipelineRequest: PipelineBuildRequest, currentKey: String) async throws -> PipelineHelper {
        var pipeline: any PipelineHelper

        model.myConfig.outputData.outSents = []
        if model.currentMode != .multi, let cachedPipeline = model.pipelineCache.lookup(currentKey) {
            pipeline = cachedPipeline
        } else {
            print("requesting \(pipelineRequest.describePipeline())")
            let loadedPipeline = try await model.callPipelineLoader(for : pipelineRequest)
            //MARK: set pipeline maxwords, seqlen
            pipeline = runPostPipelineLoadActions(loadedPipeline: loadedPipeline, currentKey: currentKey)
        }
        return pipeline
    }

    func safelyLoadPipe(pipelineRequest: PipelineBuildRequest, currentKey: String) async throws -> PipelineHelper {
        var pipeline: any PipelineHelper
        do {
           pipeline = try await loadPipeMainBranch(pipelineRequest: pipelineRequest, currentKey: currentKey)
            
        } catch let loadingError as PipelineError.LoadingError {
            mainViewParams.currentStatus = handlePELoadingError(PELoadError: loadingError)
            throw loadingError
        } catch {
            mainViewParams.currentStatus = handleOtherPipelineLoadError(error: error)
            throw PipelineError.ConfigurationError.notReadyToSendToRunner
        }
        return pipeline
    }
 
    func pipelineBuildProcess(pipelineRequest: PipelineBuildRequest) async throws -> PipelineHelper{
        let currentKey = startProcessingNewRequest(pipelineRequest: pipelineRequest)
        
        var pipeline: any PipelineHelper
        defer { model.myConfig.viewSettings.showLoadProgress = false }
        pipeline = try await safelyLoadPipe(pipelineRequest: pipelineRequest, currentKey: currentKey)
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print(mainViewParams.currentStatus) }
        return pipeline
    }

    func sentenceBuildProcess(allSentences: [HashableSentence], pipeline: PipelineHelper, requestedOffset: Int) async throws -> [HashableSentence]{
        var allSentences: [HashableSentence] = allSentences
        //MARK: INGEST SENTS, trim to custom offset or 0 :: dropfirst 0 doesn't drop the 0th item in array
        allSentences = try ingestSentences(allSentences: allSentences, pipeline: pipeline)
        
        allSentences = Array(allSentences.dropFirst(max(0, requestedOffset)))
        
        try verifySentIngest(
            allSentences: allSentences,
            taggingInProgress: Bindable(mainViewParams).taggingInProgress
        )
        
        model.currentStatus = try resentenciseOnRequest(allSentences: allSentences)
        if let retokOutput = try retokeniseOnRequest(
            pipeline: pipeline,
            taggingInProgress: model.myConfig.progressConfig.taggingInProgress
        ){
            allSentences = retokOutput.allSents
            model.currentStatus = retokOutput.currentStatus
        }
        return allSentences
    }

    func runPreprocessing(pipelineRequest: PipelineBuildRequest, allSentences: [HashableSentence], requestedOffset: Int) async throws -> ProcessingRunHelper {
        var pipeline: any PipelineHelper
        var allSentences: [HashableSentence] = allSentences
        pipeline = try await pipelineBuildProcess(pipelineRequest: pipelineRequest)
        allSentences = try await sentenceBuildProcess(allSentences: allSentences, pipeline: pipeline, requestedOffset: requestedOffset)
        mainViewParams.currentStatus = getNLTagRunner(allSentences: allSentences)
        
        await MainActor.run { prepareMainSequenceMainActorPrep(allSentences: allSentences) }
        // MARK: Step 2: pass prepared data to parsing pipeline
#if DEBUG
        if mainViewParams.runfive {
            allSentences = allSentences.count > 5 ? Array(allSentences.prefix(5)) : allSentences}
#endif

        return ProcessingRunHelper(
            allSents: allSentences,
            pipeline: pipeline,
            pipelineRequest: pipelineRequest,
            requestedOffset: requestedOffset
        )
    }
    

    func runOverSentencesEncapsulated(runProcessHelper: ProcessingRunHelper) async throws {
        for sentence in runProcessHelper.allSents {
            mainViewParams.currentStatus = try await processOneSentence(
                sentence: sentence,
                sentCount: runProcessHelper.allSents.count,
                interruptSignalled: mainViewParams.interruptSignalled,
                pipeline: runProcessHelper.pipeline,
                pipelineRequest: runProcessHelper.pipelineRequest
            )

        }
        try runTaggingSuccessPreMainActorProcessing(pipelineRequest: runProcessHelper.pipelineRequest )
        try await MainActor.run {
            model.currentStatus = "Done"
            try runTaggingSuccessPostprocessing(
                taggingInProgress: Bindable(mainViewParams).taggingInProgress,
                pipeline: runProcessHelper.pipeline
            )
        }
    }

    func runMainTaggingTask(requestedOffset: Int, taggingInProgress: Binding<Bool>){
        Task {
            do {
                let allSentences: [HashableSentence] = []
                for pipelineRequest in model.myConfig.parsingConfig.pipelineRequests {
                    let runProcessHelper = try await runPreprocessing(pipelineRequest: pipelineRequest, allSentences: allSentences, requestedOffset: requestedOffset)
                    try await runOverSentencesEncapsulated(runProcessHelper: runProcessHelper)

                }

            } catch {
                runTaggingOuterCatch(error: error)
            }
            await MainActor.run { taggingInProgress.wrappedValue = false }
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
        mainViewParams.interruptSignalled = false
        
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
        model.myConfig.outputData.safeHeaderAttribs = TaggerConfig.ExportConfig.XMLMakingWorkflow
            .makeSafeHeaderAttribs(
                myConfig: model.myConfig,
                pipelineRequest: pipelineRequest,
                fileContainerModel: model.fileContainerModel
            )
        return currentKey
    }

    
    func retokeniseOnRequest(pipeline: PipelineHelper, taggingInProgress: Bool) throws -> RetokHelper? {
        var allSentences: [HashableSentence]
        //MARK: run retokeniser if required/requested
        if model.myConfig.inputConfig.inputFileType != .txt && model.myConfig.parsingConfig.runRetokeniser && [TokenizingMethod.nltokeniser, TokenizingMethod.trained].contains(model.myConfig.parsingConfig.tokenizingMethod) {
            mainViewParams.currentStatus = "retokenizing"
            if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
                print("Retokenising")
            }
            allSentences = try model.myConfig.retokenisationEncapsulator(
                myConfig: model.myConfig,
                pipeline: pipeline,
                taggingInProgress: taggingInProgress
            )
            return RetokHelper(
                allSents: allSentences,
                currentStatus: mainViewParams.currentStatus)
        } else {
            return nil
        }
    }
    
    func resentenciseOnRequest(allSentences: [HashableSentence]) throws -> String {
        //MARK: run resentenciser on request
        if ![InputFileType.txt, InputFileType.manual].contains(model.myConfig.inputConfig.inputFileType) && model.myConfig.parsingConfig.runResentenciser{
            
            model.myConfig.inputData.resentencizerOutputStrings = try TaggerConfig.ParsingConfig.SentencizationWorkflow.desentenciseAndResentencise(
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
        mainViewParams.loadedPipelines.append(pipeline)
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("allRunOutputs length == \(model.allRunOutputs.count)")
        }
    }
    
    func runTaggingSuccessPreMainActorProcessing(pipelineRequest: PipelineBuildRequest ) throws{
        model.myConfig.progressConfig.exitCondition = mainViewParams.interruptSignalled ? "Interrup requested" : "ProcessingComplete"
        //MARK: print
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("exit condition == \(model.myConfig.progressConfig.exitCondition)")
        }
        try model.myConfig.progressConfig.dumpDetailsForRunExplicit(
            myConfig: model.myConfig,
            taggingInProgress: model.myConfig.progressConfig.taggingInProgress
        )
        model.runOutput = TaggerConfig.PostPipelineWorkflow
            .makeTidyRunOutput(myConfig: model.myConfig, pipelineRequest: pipelineRequest, model: model)
    }
    func sentenceTaggingMainActorSuccess(){
        model.myConfig.progressConfig.processedCount += 1
        model.myConfig.progressConfig.appleProgress.completedUnitCount = Int64(model.myConfig.progressConfig.processedCount)
    }
    
    func processOneSentence(sentence: HashableSentence, sentCount: Int, interruptSignalled: Bool, pipeline: PipelineHelper, pipelineRequest: PipelineBuildRequest) async throws -> String{
        print(sentCount)
        if !interruptSignalled{
            // if model.myConfig.parsingConfig.runExplicit { print("processing line 232") }
            mainViewParams.currentStatus = "Ready to tag"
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
            await MainActor.run {  sentenceTaggingMainActorSuccess() }
            return mainViewParams.currentStatus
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
            allSentInternal = try TaggerConfig.ParsingConfig.SentencizationWorkflow.ingestSentences(currentStatus: mainViewParams.currentStatus, myConfig: model.myConfig, pipeline: pipeline)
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
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 {
            print(model.myConfig.parsingConfig.describePipeline(pipepline: loadedPipeline))
            print("Pipelinemax_words = \(loadedPipeline.maxWords) @ 228")
        }
    }

    func handlePELoadingError(PELoadError: PipelineError.LoadingError) -> String {
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline: \(PELoadError)") }
        model.myConfig.progressConfig.processingStatus = .failed
        return "Error loading pipeline."
    }
    func handleOtherPipelineLoadError(error: Error)-> String {
        if model.myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline funct internal 1074: \(error)") }
        model.myConfig.progressConfig.processingStatus = .failed
        return "Error loading pipeline."
    }

    // MARK: tagging :
    /// actually do tagging here
    func runTagging(
        taggingInProgress: Binding<Bool>,
        isFirstRun: Binding<Bool>
    ) {
        // MARK: parameters, initialisations for task
        @Bindable var model = model
//        let pipelineCache: PipelineCache = model.pipelineCache
        let requestedOffset: Int = model.requestedOffset
        runPretaskOperations(
            taggingInProgress: Bindable(mainViewParams).taggingInProgress,
            isFirstRun: Bindable(mainViewParams).isFirstRun
        )
        runMainTaggingTask(
            requestedOffset: requestedOffset,
            taggingInProgress: Bindable(mainViewParams).taggingInProgress
        )
        
    }
    
}

struct RetokHelper{
    let allSents: [HashableSentence]
    let currentStatus: String
}

struct ProcessingRunHelper{
    let allSents: [HashableSentence]
    let pipeline: PipelineHelper
    let pipelineRequest: PipelineBuildRequest
    let requestedOffset: Int
}
