//
//  AppModelClass.swift
//  Tagger
//
//  Created by Adam on 11/11/2026.
//
import Foundation
import Combine

@Observable
class AppModel {
    var runNum: Int = 1
    var currentMode: ParsingType = .multi
    var myConfig = TaggerConfig()
    var allRunOutputs: [RunOutput] = []
    var runOutput: RunOutput?
    var builtSents: [BuiltSentHolder] = []
    var tempTokens: [TempToken] = []
    var toks: [TempToken] = []
    var fileContainerModel:SourceFileContainerModel = SourceFileContainerModel()
    var pretokSentsOut: [HashableSentence] = []
    var requestedOffset: Int = 0
    var usePreviousRun: Bool = false
    var safeHeaderAttribs: XmlHeaderAttribs = XmlHeaderAttribs()
    var runsToCompare: [RunOutput] = []
    var runOutputFileList: [OutputFileListHelper] = []
    var outputLines: [String] = []
    var outSents: [Sentence] = []
    var outErrors: [OutputError] = []
    var runComparisonAlertMessage: String?
    var runHelpers: [RunSelectorHelper] = []
    var isLoading: Bool = false
    var loadedCount: Int = 0
    var loadStatus: String = ""
    var currentStatus: String = ""
    var mainViewParams = MainViewParams()
    
//    var runFiles: [URL] = []

    @ObservationIgnored
    let pipelineCache = PipelineCache()
    
    /// 1. Array of missing configuration items
    var missingReqs: [String] {
        var missing: [String] = []
        // Rule 1: Check input file exists in sandbox
        if fileContainerModel.localSandboxFileURL == nil && myConfig.inputConfig.inputFileType != .manual{
            missing.append("Input File")
        }
        let ext = fileContainerModel.localSandboxFileURL?.pathExtension ?? "nil"
        if  myConfig.inputConfig.inputFileType.allowedReadExt.contains(ext) == false  && myConfig.inputConfig.inputFileType != .manual {
            missing.append("extension-InputType Mismatch")
        }
        if myConfig.inputConfig.inputFileType == .manual && myConfig.inputData.builtSents.count == 0 {
            missing.append("No built sents found")
        }
        if myConfig.exportConfig.fileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append("Output Filename")
        }
        if myConfig.exportConfig.targetFolderURL == nil { // and in sandbox || has auth.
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

    var loadTotal: Int {
        if myConfig.parsingConfig.modelArchitecture == .distilbert {
            return 4
        } else {
            return 10
        }
    }
    var unreadCount: Int {
        allRunOutputs.reduce(0) { $1.runMetas.unread ? $0 + 1 : $0 }
    }

    // is there a previous run
    var previousRun: [RunOutput] {
        if allRunOutputs.count == 0 {
            return []
        } else if allRunOutputs.count == 1 {
            return allRunOutputs
        } else {
            let sorted = allRunOutputs.sorted {$0.runMetas.safeHeaderAttribs.taggingDate < $1.runMetas.safeHeaderAttribs.taggingDate}
            if let mostRecent = sorted.last{
                return [mostRecent]
            } else {
                return []
            }
        }
    }
    /// determine if a previous run that does exist is actually resumable
    var previousResumable: Bool {
        if previousRun.count >= 1  && previousRun[0].runMetas.processingStatus.interruptRequested == "True" {
            return true
        } else {
            return false
        }
    }

    
    var isMultiMode: Bool{
            get {currentMode == .multi} // check whether the currentMode is equal to multi. If it is, we're in multimode, so this will give True. // enum to Bool translation
            set {currentMode = newValue ? .multi : .single} // to SET, look at the new value, ; if this new value is True, return multi, else, single
    }

    //MARK : methods for phase 1 : preprocessing
    //

    // 1.2 building sentences ::
    /// sentenceBuildProcess, ingestSentences, verifySentIngest, resentencise/tok on request
    func sentenceBuildProcess(allSentences: [HashableSentence], pipeline: PipelineHelper, requestedOffset: Int) async throws -> [HashableSentence]{
        var allSentences: [HashableSentence] = allSentences
        //MARK: INGEST SENTS, trim to custom offset or 0 :: dropfirst 0 doesn't drop the 0th item in array
        allSentences = try ingestSentences(allSentences: allSentences, pipeline: pipeline)
        
        allSentences = Array(allSentences.dropFirst(max(0, requestedOffset)))
        
        try verifySentIngest(
            allSentences: allSentences,
            taggingInProgress: mainViewParams.taggingInProgress
        )
        
        currentStatus = try resentenciseOnRequest(allSentences: allSentences)
        if let retokOutput = try retokeniseOnRequest(
            pipeline: pipeline,
            taggingInProgress: myConfig.progressConfig.taggingInProgress
        ){
            allSentences = retokOutput.allSents
            currentStatus = retokOutput.currentStatus
        }
        return allSentences
    }

    func verifySentIngest(allSentences: [HashableSentence], taggingInProgress: Bool) throws {
        guard !allSentences.isEmpty else {
            mainViewParams.taggingInProgress = false
            myConfig.viewSettings.showProcessingProgress = false
            myConfig.progressConfig.processingStatus = .failed
            print("noSentencesLoaded case 1158")
            throw PipelineError.IngestionError.noSentencesLoaded
        }
    }

    func ingestSentences(allSentences: [HashableSentence], pipeline: PipelineHelper) throws  -> [HashableSentence] {
        var allSentInternal: [HashableSentence]
        myConfig.viewSettings.showProcessingProgress = true
        if allSentences == [] && myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("all sents empty, so loading, current mode ==  \(myConfig.parsingConfig.parsingType)")
            // && model.myConfig.parsingConfig.parsingType != ParsingType.multi
            allSentInternal = try TaggerConfig.ParsingConfig.SentencizationWorkflow.ingestSentences(currentStatus: mainViewParams.currentStatus, myConfig: myConfig, pipeline: pipeline)
            return allSentInternal
        } else {
            print("using previous value of allsents")
            return allSentences
        }
    }

    func resentenciseOnRequest(allSentences: [HashableSentence]) throws -> String {
        //MARK: run resentenciser on request
        if ![InputFileType.txt, InputFileType.manual].contains(myConfig.inputConfig.inputFileType) && myConfig.parsingConfig.runResentenciser{
            
            myConfig.inputData.resentencizerOutputStrings = try TaggerConfig.ParsingConfig.SentencizationWorkflow.desentenciseAndResentencise(
                sentsToDiscard: allSentences,
                myConfig: myConfig
            )
            myConfig.parsingConfig.runRetokeniser = true
            return "resentencised"
        } else {
            return "don't need to resent"
        }
    }
        

    func retokeniseOnRequest(pipeline: PipelineHelper, taggingInProgress: Bool) throws -> RetokHelper? {
        var allSentences: [HashableSentence]
        //MARK: run retokeniser if required/requested
        if myConfig.inputConfig.inputFileType != .txt && myConfig.parsingConfig.runRetokeniser && [TokenizingMethod.nltokeniser, TokenizingMethod.trained].contains(myConfig.parsingConfig.tokenizingMethod) {
            mainViewParams.currentStatus = "retokenizing"
            if myConfig.parsingConfig.verbosity.rawValue > 1 {
                print("Retokenising")
            }
            allSentences = try myConfig.retokenisationEncapsulator(
                myConfig: myConfig,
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

    // 1.3 NLTag
    func getNLTagRunner(allSentences: [HashableSentence])-> String {
        // optional chunk to test build-in NL parsing, send POS, lemmas to cols 8,9
//                        currentStatus = "getting NL Tags"
        if myConfig.parsingConfig.verbosity.rawValue > 1 {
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


    
    // 1.3 load pipeMainbranch
    //// call pipelineLoader, RunPostPipelineLoadActions
    func loadPipeMainBranch(pipelineRequest: PipelineBuildRequest, currentKey: String) async throws -> PipelineHelper {
        var pipeline: any PipelineHelper

        myConfig.outputData.outSents = []
        if currentMode != .multi, let cachedPipeline = pipelineCache.lookup(currentKey) {
            pipeline = cachedPipeline
        } else {
            print("requesting \(pipelineRequest.describePipeline())")
            let loadedPipeline = try await callPipelineLoader(for : pipelineRequest)
            //MARK: set pipeline maxwords, seqlen
            pipeline = runPostPipelineLoadActions(loadedPipeline: loadedPipeline, currentKey: currentKey)
        }
        return pipeline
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
                    pipeline = try await loader.loadBERTlikePipeline(myConfig: myConfig, pipelineBuildRequest: pipelineRequest) { step, message in
                        loadedCount = step
                        loadStatus = message
                    }
                case .rnn:
                    print("case rnn")
                    let loader = RNNPipelineLoader()
                    pipeline = try await loader.loadRNNpipeline(myConfig: myConfig, pipelineBuildRequest: pipelineRequest) { step, message in
                        loadedCount = step
                        loadStatus = message
                    }
                case .cnnBiLSTM:
                    print("case cnn")
                    let loader = CNNBiLSTMPipelineLoader()
                    pipeline = try await loader.loadCNNBiLSTMpipe(myConfig: myConfig, pipelineBuildRequest: pipelineRequest) { step, message in
                        loadedCount = step
                        loadStatus = message
                    }
            }
        } catch {
            if myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline: \(error)") }
           myConfig.viewSettings.showLoadProgress = false
           myConfig.progressConfig.processingStatus = .failed
            throw error                       // the original, specific error
        }
        return pipeline
    }

    func runPostPipelineLoadActions(loadedPipeline: PipelineHelper, currentKey: String)-> PipelineHelper{
        let pipeline: any PipelineHelper
        propagatePipelineDetails(loadedPipeline: loadedPipeline)
        mainViewParams.currentPipelineLoaded = true
        mainViewParams.currentPipelineDesc = myConfig.parsingConfig.describePipeline(pipepline: loadedPipeline)
        requestedOffset = 0 // reset offset to 0 if not using previous model to avoid partial processing
        pipeline = loadedPipeline
        pipelineCache.store(pipeline, key: currentKey)
        return pipeline
        }

    func propagatePipelineDetails(loadedPipeline: PipelineHelper){
        if let subAwarePipeline = loadedPipeline as? SubtokenAwarePipelineHelper {
            myConfig.outputData.safeHeaderAttribs.maxSeqLen = String(subAwarePipeline.seqLen)
            myConfig.parsingConfig.maxSeqLen = subAwarePipeline.seqLen
            if myConfig.parsingConfig.verbosity.rawValue > 1 {
                print("maxSeqLen = \(subAwarePipeline.seqLen) @ 232")
            }
        }
        myConfig.parsingConfig.maxWords = loadedPipeline.maxWords
        myConfig.outputData.safeHeaderAttribs.maxWords = String(loadedPipeline.maxWords)
        if myConfig.parsingConfig.verbosity.rawValue > 1 {
            print(myConfig.parsingConfig.describePipeline(pipepline: loadedPipeline))
            print("Pipelinemax_words = \(loadedPipeline.maxWords) @ 228")
        }
    }

    // 1.4 prepare mainactor
    func prepareMainSequenceMainActorPrep(allSentences: [HashableSentence]){
        myConfig.progressConfig.totalCount = allSentences.count
        myConfig.progressConfig.appleProgress = Progress(totalUnitCount: Int64(max(allSentences.count, 1)))
        myConfig.progressConfig.startTime = Date()
    }


    
    
    // 1.5 off main actor- load pipe ::

    func pipelineBuildProcess(pipelineRequest: PipelineBuildRequest) async throws -> PipelineHelper{
        let currentKey = startProcessingNewRequest(pipelineRequest: pipelineRequest)
        
        var pipeline: any PipelineHelper
        defer { myConfig.viewSettings.showLoadProgress = false }
        pipeline = try await safelyLoadPipe(pipelineRequest: pipelineRequest, currentKey: currentKey)
        if myConfig.parsingConfig.verbosity.rawValue > 1 { print(mainViewParams.currentStatus) }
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

    func handlePELoadingError(PELoadError: PipelineError.LoadingError) -> String {
        if myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline: \(PELoadError)") }
        myConfig.progressConfig.processingStatus = .failed
        return "Error loading pipeline."
    }
    func handleOtherPipelineLoadError(error: Error)-> String {
        if myConfig.parsingConfig.verbosity.rawValue > 1 { print("Failed to load pipeline funct internal 1074: \(error)") }
        myConfig.progressConfig.processingStatus = .failed
        return "Error loading pipeline."
    }


    
    
    
    


    
    
    // near end
    func runTaggingSuccessPostprocessing(taggingInProgress: Bool, pipeline: PipelineHelper) throws {
        mainViewParams.taggingInProgress = false
        myConfig.progressConfig.processingStatus = .success
        guard let runOutput = runOutput else { throw PipelineError.ProcessingError.noRunOutput }
        allRunOutputs.append(runOutput)
        mainViewParams.loadedPipelines.append(pipeline)
        if myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("allRunOutputs length == \(allRunOutputs.count)")
        }
    }

    // MARK: tagging :
    /// actually do tagging here
    func runTagging(
        taggingInProgress: Bool,
        isFirstRun: Bool
    ) {
        // MARK: parameters, initialisations for task
//        let pipelineCache: PipelineCache = model.pipelineCache
        let requestedOffset: Int = requestedOffset
        runPretaskOperations(
            taggingInProgress: mainViewParams.taggingInProgress,
            isFirstRun: mainViewParams.isFirstRun
        )
        runMainTaggingTask(
            requestedOffset: requestedOffset,
            taggingInProgress: mainViewParams.taggingInProgress
        )
        
    }
    func runPretaskOperations(taggingInProgress: Bool,
                              isFirstRun: Bool){
        if !isFirstRun {
            myConfig.runResetters()
        } else {
            mainViewParams.isFirstRun = false
        }
        
        mainViewParams.taggingInProgress = true
        mainViewParams.interruptSignalled = false
        
        myConfig.parsingConfig.verbosity = .level2
        myConfig.progressConfig.hasStarted = true
        
        if currentMode == ParsingType.single {
            myConfig.parsingConfig.pipelineRequests =  [PipelineBuildRequest(
                languageCode: myConfig.parsingConfig.selectedLanguage,
                base: myConfig.parsingConfig.modelArchitecture,
                treebank: myConfig.parsingConfig.selectedTreebank
            )]
        }
    }


    func runMainTaggingTask(requestedOffset: Int, taggingInProgress: Bool){
        Task {
            do {
                let allSentences: [HashableSentence] = []
                for pipelineRequest in myConfig.parsingConfig.pipelineRequests {
                    let runProcessHelper = try await runPreprocessing(pipelineRequest: pipelineRequest, allSentences: allSentences, requestedOffset: requestedOffset)
                    try await runOverSentencesEncapsulated(runProcessHelper: runProcessHelper)

                }

            } catch {
                runTaggingOuterCatch(error: error)
            }
            await MainActor.run { mainViewParams.taggingInProgress = false }
        }
    }
    
    func runTaggingOuterCatch(error: Error){
        myConfig.progressConfig.processingStatus = .failed
        myConfig.viewSettings.showProcessingProgress = false
        myConfig.progressConfig.handlePipelineErrorAlerts(error: error)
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
            currentStatus = "Done"
            try runTaggingSuccessPostprocessing(
                taggingInProgress: mainViewParams.taggingInProgress,
                pipeline: runProcessHelper.pipeline
            )
        }
    }
    
    func processOneSentence(sentence: HashableSentence, sentCount: Int, interruptSignalled: Bool, pipeline: PipelineHelper, pipelineRequest: PipelineBuildRequest) async throws -> String{
        print(sentCount)
        if !interruptSignalled{
            // if model.myConfig.parsingConfig.runExplicit { print("processing line 232") }
            mainViewParams.currentStatus = "Ready to tag"
            var sentResult: OnSentResult?
            if let bertDerivedPipe = pipeline as? BERTderivedPipelineHelper{
                sentResult = try bertDerivedPipe.runOnSentence(sentence, myConfig: myConfig, pipelineRequest: pipelineRequest)
            } else if let cnnPipeline = pipeline as? CNNBiLSTMPipeline {
                sentResult =  cnnPipeline.runOnSentence(sentence, myConfig: myConfig)
            } else {
                if let rnnPipeline = pipeline as? RNNPipeline {
                    sentResult = rnnPipeline.runOnSentence(sentence, myConfig: myConfig)
                }
            }
            
            if let success =  sentResult { processSentsFromPipeline(sentResult: success ) }
            await MainActor.run {  sentenceTaggingMainActorSuccess() }
            return mainViewParams.currentStatus
        } else {
            return "Interrupt signalled"
        }
    }
    
    /// pipelinebuild process, sentence build process, NLtag, prepare mainseqMainActor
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
    //1.1 make request
    func startProcessingNewRequest(pipelineRequest: PipelineBuildRequest) -> String {
        let currentKey = pipelineRequest.makePipeReqKey()
        
        myConfig.progressConfig.processingStatus = .inprogress
        myConfig.viewSettings.showLoadProgress = true
        myConfig.viewSettings.showProcessingProgress = false
        
        myConfig.parsingConfig.key = currentKey
        myConfig.outputData.safeHeaderAttribs = TaggerConfig.ExportConfig.XMLMakingWorkflow
            .makeSafeHeaderAttribs(
                myConfig: myConfig,
                pipelineRequest: pipelineRequest,
                fileContainerModel: fileContainerModel
            )
        return currentKey
    }

    
    func runTaggingSuccessPreMainActorProcessing(pipelineRequest: PipelineBuildRequest ) throws{
        myConfig.progressConfig.exitCondition = mainViewParams.interruptSignalled ? "Interrup requested" : "ProcessingComplete"
        //MARK: print
        if myConfig.parsingConfig.verbosity.rawValue > 1 {
            print("exit condition == \(myConfig.progressConfig.exitCondition)")
        }
        try myConfig.progressConfig.dumpDetailsForRunExplicit(
            myConfig: myConfig,
            taggingInProgress: myConfig.progressConfig.taggingInProgress
        )
        runOutput = TaggerConfig.PostPipelineWorkflow
            .makeTidyRunOutput(myConfig: myConfig, pipelineRequest: pipelineRequest, model: self)
    }
    
    func processSentsFromPipeline(sentResult: OnSentResult)   {
        switch sentResult.resultType {
            case .success:
                print("successful parse, adding to model.myconfig.outputdata.outsents")
                myConfig.outputData.outSents.append(
                    TaggerConfig.PostPipelineWorkflow.postprocessSentence(sentence: sentResult.sentence, parsedTokens: sentResult.decoded)
                )
            default:
                myConfig.outputData.outErrors.append(TaggerConfig.PostPipelineWorkflow.postprocessErrorSent(sentResult: sentResult))
                print("error handled")
        }
        if myConfig.parsingConfig.verbosity.rawValue > 1 { print("awaitng mainactor line 237") }
    }


    func sentenceTaggingMainActorSuccess(){
        myConfig.progressConfig.processedCount += 1
        myConfig.progressConfig.appleProgress.completedUnitCount = Int64(myConfig.progressConfig.processedCount)
    }


     
    // add a leading edge swipe to set as run1, run2
    //MARK: Methods

        


        


    func addRemoveForComparison(run: RunOutput) {
        var existingIDs: [String] = []
        for run in runsToCompare{ existingIDs.append(run.runID) }
        if  existingIDs.contains(run.runID){
            runsToCompare.removeAll {$0.runID == run.runID}
        } else {
            if runsToCompare.count == 2 {
                runComparisonAlertMessage = "2 items already present"
            } else {
                runsToCompare.append(run)
            }
        }
    }
    
    /// func to take an already evaluated runID and then do a delete on it, to avoid simultaneous access attempts from getID and deleteItem
    func deleteRun(runID: String){ allRunOutputs.removeAll {$0.runID == runID} }

    
    func makeRunLabel(run: RunOutput, num: Int) -> String{
         "Run \(num + 1): \(run.runMetas.sourceFileName) | \(run.runMetas.lang) | \(run.runMetas.safeHeaderAttribs.modelArchitecture) | \(run.runMetas.treebank) | \(run.runMetas.exportFormat)"
    }

    
    func insertTempToken(_ position: InsertPosition, relativeTo id: UUID){
        guard let index = toks.firstIndex(where: { $0.id == id }) else { return }
        let newItem = TempToken(form: "")
        let insertionIndex = (position == .before) ? index : index + 1
        toks.insert(newItem, at: insertionIndex)
    }
    
    func runResetters(){
        builtSents = []
        tempTokens = []
        toks = []
        pretokSentsOut = []
        outputLines = []
    }
    func removePretokSent(_ offsets: IndexSet){
        guard let index = offsets.first, pretokSentsOut.indices.contains(index) else { return }
        let idToRemove = pretokSentsOut[index].id
        pretokSentsOut.removeAll { $0.id == idToRemove }
    }
    
    func safelyProcessRunURL(selectedURL: URL){
        do {
            let data = try Data(contentsOf: selectedURL)
            let loadedResult = try JSONDecoder().decode(RunOutput.self, from: data)
            allRunOutputs.append(loadedResult)
        } catch {
            print("Failed to decode: \(error)")
        }
    }
    func loadRunSummaries() {
        guard let runsDir = try? PipelineServices.ResultStorageManager.getRunsDirectory() else { return }
        do {
            let contents = try FileManager.default.contentsOfDirectory(
                at: runsDir,
                includingPropertiesForKeys: [.creationDateKey],
                options: [.skipsHiddenFiles]
            )
            let jsonFiles = contents.filter { $0.pathExtension == "json" }
            var runHelpers: [RunSelectorHelper] = []
            for fileURL in jsonFiles {
                if let data = try? Data(contentsOf: fileURL){
                    if let wrapper = try? JSONDecoder().decode(RunFileWrapper.self, from: data) {
                        let newHelper = RunSelectorHelper(runMetas: wrapper.runMetas, jsonFile: fileURL)
                        runHelpers.append(newHelper)
                    }
                }
            }
            self.runHelpers = runHelpers
        } catch {
            print("Failed to list runs directory: \(error)")
        }
    }
    // runMethods

    func runXMLWriter(run: RunOutput)  throws -> URL? {
        var savedURL: URL?
        var outputString: String?
        guard myConfig.exportConfig.targetFolderURL != nil else {
            if myConfig.parsingConfig.verbosity.rawValue > 1{ print("Guard 661 fail") }
            throw PipelineError.ExportError.outputFolderCreationError
        }
        outputString = OutputFunctions.makeSentDictionary(
            runs: allRunOutputs,
            safeHeaderAttribs: run.runMetas.safeHeaderAttribs,
            processingStatus: run.runMetas.processingStatus
        )
        guard let outputString else {
            savedURL = nil
            throw PipelineError.ExportError.makeExportContentError
        }
        savedURL = try PipelineServices.ExporterService.exportDataToFile(
            exportContent: outputString,
            customName: run.runID,
            targetFolderURL: myConfig.exportConfig.targetFolderURL!,
            exportFormat: .xml,
            verbosity: .level2
        )
        if let savedURL = savedURL{
            return savedURL
        } else {
            return nil
        }
    }
    

    enum OutputFunctions{
    static func consolidateRunsToXML(runs: [RunOutput]){
        var consolidatedSents: [ConsolidatedSentence] = []
        var consolidatedTokens: [ConsolidatedToken] = []
        for (runNum, run) in runs.enumerated(){
            // process sent
            let key = "\(run.runMetas.safeHeaderAttribs.modelArchitecture)_\(run.runMetas.treebank)"
            var currentSentID: String = ""
            for sent in run.runData.sents{
                if runNum == 0 {
                    currentSentID = sent.sentID
                }
                // process token
                for token in sent.conllData{
                    var tokid: Int = 0
                    var form: String = ""
                    var unwrappedUUID: String = ""
                    var posData: [ConsolidatedAnnotationData] = []
                    var lemmaData: [ConsolidatedAnnotationData] = []
                    var featsData: [ConsolidatedAnnotationData] = []
                    var headData: [ConsolidatedAnnotationData] = []
                    var deprelData: [ConsolidatedAnnotationData] = []
                    if runNum == 0 {
                        tokid = token.tokid
                        form = token.form
                        unwrappedUUID = token.preservedUUID ?? "_"
                    }
                    posData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                    lemmaData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.lemma))
                    featsData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.feats))
                    headData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.head))
                    deprelData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.deprel))

                    // do this to add token
                    consolidatedTokens.append(
                        ConsolidatedToken(
                            tokid: tokid,
                            tokUUID: unwrappedUUID,
                            form: form,
                            posData: posData,
                            lemmaData: lemmaData,
                            featsData: featsData,
                            headData: headData,
                            deprelData: deprelData
                        )
                    )
                }
            }
            consolidatedSents.append(
                ConsolidatedSentence(
                    sentID: currentSentID,
                    consolidatedData: consolidatedTokens)
            )
            consolidatedTokens = []
        }
    }

        
    static func processOneToken(token: Token, toksInCurrentSent: Dictionary<String,ConsolidatedToken>, runDesc: String) -> ConsolidatedToken {
        var currentToken: ConsolidatedToken
        let currentTokID: String
        
        currentTokID = token.unwrappedUUID
        if toksInCurrentSent.keys.contains(currentTokID){
            currentToken = toksInCurrentSent[currentTokID]!
        } else {
            currentToken = ConsolidatedToken(
                tokid: token.tokid,
                tokUUID: token.unwrappedUUID,
                form: token.form,
                posData: [],
                lemmaData: [],
                featsData: [],
                headData: [],
                deprelData: []
            )
        }
        for thisAnnotation in AnnotationsToCondolidate.allCases{
            currentToken.appendAnnotations(conllDataToken: token, runDesc: runDesc, annotation: thisAnnotation)
        }
        return currentToken

    }
    
    static func processOneSentence(sentToTokDict: Dictionary<String,[String:ConsolidatedToken]>, sent: Sentence, runDesc: String) -> (Dictionary<String,ConsolidatedToken>, String) {
        let currentSentID = sent.sentID
        var toksInCurrentSent: Dictionary<String,ConsolidatedToken> = [:]
        if sentToTokDict.keys.contains(currentSentID){
            toksInCurrentSent = sentToTokDict[currentSentID]!
        } else {
            toksInCurrentSent = [:]
        }
        for token in sent.conllData{
            let currentToken = processOneToken(token: token, toksInCurrentSent: toksInCurrentSent, runDesc: runDesc)
            toksInCurrentSent[currentToken.tokUUID] = currentToken
        }
        return (toksInCurrentSent: toksInCurrentSent, currentSentID: currentSentID)
    }
    
        static func makeSentDictionary(runs: [RunOutput], safeHeaderAttribs: XmlHeaderAttribs,processingStatus: ProcessingStatus )-> String {
            var currentSentID: String = ""
            var toksInCurrentSent: Dictionary<String,ConsolidatedToken> = [:]
            var sentToTokDict: Dictionary<String,[String:ConsolidatedToken]> = [:]
            for run in runs{
                let runDesc = [run.runMetas.safeHeaderAttribs.modelArchitecture, run.runMetas.lang, run.runMetas.treebank].joined(separator: "_")
                for sent in run.runData.sents{
                    (toksInCurrentSent, currentSentID) = OutputFunctions.processOneSentence(sentToTokDict: sentToTokDict, sent: sent, runDesc: runDesc)
                    sentToTokDict[currentSentID] = toksInCurrentSent
                }
            }
            var myStringDump: [String] = []
            var sentNum: Int = 0
            var tokNum: Int = 0
            for key in sentToTokDict.keys{
                sentNum += 1
                myStringDump.append("<s id = \"\(key.xmlEscaped)\" num=\"\(sentNum)\">\n")
                let blob = sentToTokDict[key]!
                let str = blob.values
                    .sorted {$0.tokid < $1.tokid}
                    .map { $0.asXML}
                    .joined(separator: "\n")
                myStringDump.append(str)
                myStringDump.append("\n</s>\n\n")
                tokNum += blob.values.count
            }
            
            let xmlHeader = TaggerConfig.ExportConfig.XMLMakingWorkflow.makeSentDictionaryHeader(
                sentNum: sentNum,
                tokNum: tokNum,
                safeHeaderAttribs: safeHeaderAttribs,
                processingStatus: processingStatus
            )
            let xmlFooter = """
    </p>
    </body>
    </text>
    </TEI.2>
    """
            let outputString = [xmlHeader, myStringDump.joined(separator: "\n"), xmlFooter].joined(separator: "\n")
            return outputString
        }
    }
    
}

/// cache object to hold the currently loaded pipeline and allow verification of change
@MainActor
final class PipelineCache: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    @Published var isLive: Bool = false
    var key: PipelineKey?
    private var pipeline: (any PipelineHelper)?

    func lookup(_ newKey: String) -> (any PipelineHelper)? {
        if let pipeline, key == newKey { return pipeline }   // reuse
        pipeline = nil
        key = nil                            // else release the old one FIRST
        isLive = false
        return nil
    }
    func store(_ newPipeline: any PipelineHelper, key newKey: String) {
        print("running store function")
        pipeline = newPipeline
        key = newKey
        isLive = true
        print("live status inside func == \(isLive)")
    }
    func evict() { pipeline = nil; key = nil }
    init(){}
}

/// class for interacting with the sandbox
@Observable
class SourceFileContainerModel {
    // to make a shared, mutable state container across multiple views -->> use Class
    var localSandboxFileURL: URL?
    var selectedFileName: String { localSandboxFileURL?.lastPathComponent ?? "No file selected" }
}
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
    var runfive: Bool = false
}
