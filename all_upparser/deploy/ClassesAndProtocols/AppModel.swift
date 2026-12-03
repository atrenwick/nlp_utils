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
    // add a leading edge swipe to set as run1, run2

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

    func processSentsFromPipeline(sentResult: OnSentResult)   {
        switch sentResult.resultType {
            case .success:
                print("successful parse, adding to model.myconfig.outputdata.outsents")
                myConfig.outputData.outSents.append(
                    PostPipelineWorkflow.postprocessSentence(sentence: sentResult.sentence, parsedTokens: sentResult.decoded)
                )
            default:
                myConfig.outputData.outErrors.append(PostPipelineWorkflow.postprocessErrorSent(sentResult: sentResult))
                print("error handled")
        }
        if myConfig.parsingConfig.verbosity.rawValue > 1 { print("awaitng mainactor line 237") }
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
    
    

    

    enum OutputFunctions{
    static func consolidateRunsToXML(runs: [RunOutput]){
        var consolidatedSents: [ConsolidatedSentence] = []
        var consolidatedTokens: [ConsolidatedToken] = []
        for (runNum, run) in runs.enumerated(){
            // process sent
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
                        // do this to add token
                        let key = "\(run.runMetas.safeHeaderAttribs.modelArchitecture)_\(run.runMetas.treebank)"
                        tokid = token.tokid
                        form = token.form
                        unwrappedUUID = token.preservedUUID ?? "_"
                        posData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        lemmaData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        featsData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        headData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        deprelData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                    } else {
                        let key = "\(run.runMetas.safeHeaderAttribs.modelArchitecture)_\(run.runMetas.treebank)"
                        posData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        lemmaData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        featsData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        headData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                        deprelData.append(ConsolidatedAnnotationData(source: "\(key)", value: token.upos))
                    }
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
    
    static func processRunPair(run1: RunOutput, run2: RunOutput)-> [ComparisonElement] {
        var internalResults: [ComparisonElement] = []
        for (sent1, sent2) in zip(run1.runData.sents, run2.runData.sents){
            for (token1, token2) in zip(sent1.conllData, sent2.conllData){
                internalResults.append(
                    ComparisonElement(
                        uuid: token1.unwrappedUUID,
                        tokID: String(token1.tokid),
                        form: token1.form,
                        pos1: token1.upos == "_" ? token1.xpos : token1.upos,
                        pos2: token2.upos == "_" ? token2.xpos : token2.upos,
                        lemma1: token1.lemma,
                        lemma2: token2.lemma,
                        feats1: token1.feats,
                        feats2: token2.feats,
                        deprel1: token1.deprel,
                        deprel2: token2.deprel,
                        head1: token1.head,
                        head2: token2.head,
                    )
                )
            }
        }
        return internalResults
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
