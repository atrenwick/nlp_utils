//
//  TaggerConfig.swift
//  Tagger
//
//  Created by Adam on 28/10/2026.
//  Structure containing settings, etc for tagging runs

import Foundation

struct TaggerConfig{
    // MARK: vars to bring in substructs
    var id = UUID()
    var inputConfig: InputConfig
    var parsingConfig: ParsingConfig
    var exportConfig: ExportConfig
    var progressConfig: ProgressConfig
    var inputData: InputData
    var outputData : OutputData
    var viewSettings: ViewSettings
    
    struct InputConfig{
        var inputFileType: InputFileType
        var selectedInputFile: URL?
        var displayName: String
        var detectLanguage: Bool
        var matchFileNameType: Bool
        init(
            inputFileType: InputFileType? = nil,
            detectLanguage: Bool? = nil,
            matchFileNameType: Bool? = nil,
            displayName: String? = nil,
            selectedInputFile: URL? = nil
        ){
            self.inputFileType = TaggerConfig.resolveRawRep(passed: inputFileType, key: "inputFileTypeDefault", fallback: InputFileType.txt )
            self.detectLanguage = TaggerConfig.resolveBool(passed: detectLanguage, key: "detectLangDefault", default: true)
            self.matchFileNameType = TaggerConfig.resolveBool(passed: matchFileNameType, key: "matchFileNameTypeDefault", default: true)
            self.displayName = String(UUID().uuidString.prefix(5))
        }
        func processImportAttempt(result: Result<[URL], any Error>){
            switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let gotAccess = url.startAccessingSecurityScopedResource()
                    defer { if gotAccess { url.stopAccessingSecurityScopedResource() } }
                    do {
                        let _ = try String(contentsOf: url, encoding: .utf8)
                        // hand off to your pipeline here
                    } catch {
                        print("Failed to read file: \(error)")
                    }
                case .failure(let error):
                    print("Folder selection error: \(error.localizedDescription)")
            }
        }
    }
    
    struct ParsingConfig{
        var key: String
        var parsingType: ParsingType
        var pipelineRequests: [PipelineBuildRequest]
        var selectedArchitecture: ModelArchitecture
        var selectedLanguage: Language
        var selectedTreebank: Language.Treebank
        var maxPipelineStep: PipelineStep
        var modelArchitecture: ModelArchitecture
        var runResentenciser: Bool
        var runRetokeniser: Bool
        var tokenizingMethod: TokenizingMethod
        var sentencizingMethod: SentencizingMethod
        var insertNewTokPosition: InsertPosition
        var selectedRetokenisationType: RetokenisationType
        var priLemSource: LemmaSource
        var secLemSource: LemmaSource
        var getSecLems: Bool
        //        var runExplicit: Bool
        var loadingStatusMessage: String
        var loadingProgress: Double
        var loadingComplete: Bool
        var maxSeqLen: Int
        var maxWords: Int
        var verbosity: Verbosity
        
        // need to add = nil in init of items to truly allow no parameters to be specified
        init(
            key: String? = nil,
            parsingType: ParsingType? = nil,
            pipelineRequests: [PipelineBuildRequest]? = nil,
            selectedArchitecture: ModelArchitecture? = nil,
            selectedLanguage: Language? = nil,
            selectedTreebank: Language.Treebank? = nil,
            maxPipelineStep: PipelineStep? = nil,
            modelArchitecture: ModelArchitecture? = nil,
            runResentenciser: Bool? = nil,
            runRetokeniser: Bool? = nil,
            tokenizingMethod: TokenizingMethod? = nil,
            sentencizingMethod: SentencizingMethod? = nil,
            insertNewTokPosition: InsertPosition? = nil,
            selectedRetokenisationType: RetokenisationType? = nil,
            priLemSource: LemmaSource? = nil,
            secLemSource: LemmaSource? = nil,
            getSecLems: Bool? = nil,
            loadingStatusMessage: String? = nil,
            loadingProgress: Double? = nil,
            loadingComplete: Bool? = nil,
            maxSeqLen: Int? = nil,
            maxWords: Int? = nil,
            verbosity: Verbosity? = nil
        ){
            self.key = "XXX-XXX-XXX"
            self.parsingType = .single
            self.pipelineRequests = []
            self.selectedArchitecture = TaggerConfig.resolveRawRep(passed: selectedArchitecture, key: "modelArchitectureDefault", fallback: ModelArchitecture.cnnBiLSTM )
            self.selectedLanguage = TaggerConfig.resolveRawRep(passed: selectedLanguage, key: "selectedLanguageDefault", fallback: Language.FR )
            self.selectedTreebank = TaggerConfig.resolveRawRep(passed: selectedTreebank, key: "selectedTreebankDefault", fallback: Language.FR.defaultTB )
            self.runResentenciser = TaggerConfig.resolveBool(passed: runResentenciser, key: "runResentenciserDefault", default: false)
            self.runRetokeniser = TaggerConfig.resolveBool(passed: runRetokeniser, key: "runRetokeniserDefault", default: false)
            self.modelArchitecture = TaggerConfig.resolveRawRep(passed: modelArchitecture, key: "modelArchitectureDefault", fallback: .cnnBiLSTM)
            self.maxPipelineStep = TaggerConfig.resolveRawRep(passed: maxPipelineStep, key: "maxPipelineStepDefault", fallback: .step5 )
            self.tokenizingMethod = TaggerConfig.resolveRawRep(passed: tokenizingMethod, key: "tokenizingMethodDefault", fallback: .nltokeniser )
            self.sentencizingMethod = TaggerConfig.resolveRawRep(passed: sentencizingMethod, key: "sentencizingMethodDefault", fallback: .nlSentencizer )
            self.insertNewTokPosition = TaggerConfig.resolveRawRep(passed: insertNewTokPosition, key: "insertNewTokPositionDefault", fallback: .after )
            self.selectedRetokenisationType = TaggerConfig.resolveRawRep(passed: selectedRetokenisationType, key: "retokenisationTypeDefault", fallback: .predict )
            self.priLemSource = TaggerConfig.resolveRawRep(passed: priLemSource, key: "priLemSourceDefault", fallback: .hybrid )
            self.secLemSource = TaggerConfig.resolveRawRep(passed: secLemSource, key: "secLemSourceDefault", fallback: .rule )
            self.getSecLems = TaggerConfig.resolveBool(passed: getSecLems, key: "getSecLemsDefault")
            self.verbosity = TaggerConfig.resolveRawRep(passed: verbosity, key: "verbosityDefault", fallback: .level0)
            self.maxWords = -1
            self.maxSeqLen = 2
            self.loadingStatusMessage = ""
            self.loadingProgress  = 0.0
            self.loadingComplete = false
            self.verbosity = Verbosity.level0
        }
        
        func makePipeKeyOld() -> String {
            [modelArchitecture.keyChunk, selectedLanguage.keyChunk, selectedTreebank.keyChunk]
                .joined(separator: "-")
        }
        func isStepActive(_ step: PipelineStep) -> Bool {
            let maxStep = maxPipelineStep
            if maxStep >= step { return true }
            return false
        }
        func describePipeline(pipepline: PipelineHelper) -> PipelineDesc{
            var llm: String
            var tok: String
            switch modelArchitecture{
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
            
            return PipelineDesc(tb: selectedTreebank.shortTidy,
                                lang: selectedLanguage.displayName,
                                tok: tok,
                                llm: llm
            )
        }

        mutating func setStep(_ step: PipelineStep, isOn: Bool) {
            if isOn {
                maxPipelineStep = step
            } else {
                maxPipelineStep =
                PipelineStep(rawValue: step.rawValue - 1) ?? .step2
            }
        }
    }
    
    struct ExportConfig{
        var fileName: String
        var targetFolderURL: URL?
        var selectedExportFormat: ExportFormat
        var xmlAuthorName: String
        var xmlTitle: String
        var includeConllSentIdLine: Bool
        var includeConllSentText: Bool
        var getsubtokens: Bool
        init(
            fileName: String? = nil,
            targetFolderURL: URL? = nil,
            selectedExportFormat: ExportFormat? = nil,
            xmlAuthorName: String? = nil,
            xmlTitle: String? = nil,
            includeConllSentIdLine: Bool? = nil,
            includeConllSentText: Bool? = nil,
            getsubtokens: Bool? = nil
        ) {
            self.fileName = TaggerConfig.resolveString(passed: fileName, key: "fileName") == "" ? GeneralOutputMakingWorkflow.makeFilename() : TaggerConfig.resolveString(passed: fileName, key: "fileName")
            self.targetFolderURL = PipelineServices.ExporterService.resolveDefaultBookmark()
            self.selectedExportFormat = TaggerConfig.resolveRawRep(passed: selectedExportFormat, key: "selectedExportFormatDefault", fallback: .xml )
            self.xmlAuthorName = TaggerConfig.resolveString(passed: xmlAuthorName, key: "xmlAuthorDefault" )
            self.xmlTitle = TaggerConfig.resolveString(passed: xmlTitle, key: "xmlTitleDefault")
            self.includeConllSentIdLine = TaggerConfig.resolveBool(passed: includeConllSentIdLine, key: "includeConllSentIdLineDefault", default: true )
            self.includeConllSentText = TaggerConfig.resolveBool(passed: includeConllSentText, key: "includeConllSentTextDefault", default: true )
            self.getsubtokens = TaggerConfig.resolveBool(passed: getsubtokens, key: "getsubtokensDefault", default: true )
        }
    }
    struct ProgressConfig{
        var appleProgress: Progress
        var progressBarStyle: ProgressBarStyle
        var startTime: Date?
        var alertMessage: String?
        var exportStatusMessage: String?
        var processedCount: Int
        var totalCount: Int
        var hasStarted: Bool
        var loadTotalCount: Int
        var loadedCount: Int
        var loadingComplete: Bool
        var interruptRequested: Bool
        var exitCondition: String
        var processingStatus: ProcessingStatus
        init(
            appleProgress: Progress? = nil,
            progressBarStyle: ProgressBarStyle? = nil,
            startTime: Date? = nil,
            alertMessage: String? = nil,
            exportStatusMessage: String? = nil,
            processedCount: Int? = nil,
            totalCount: Int? = nil,
            hasStarted: Bool? = nil,
            loadTotalCount: Int? = nil,
            loadedCount: Int? = nil,
            loadingComplete: Bool? = nil,
            interruptRequested: Bool? = nil,
            exitCondition: String? = nil,
            processingStatus: ProcessingStatus = ProcessingStatus.notstarted
        ){
            self.appleProgress = Progress(totalUnitCount: 1)
            self.progressBarStyle = TaggerConfig.resolveRawRep(passed: progressBarStyle, key: "progressBarStyleDefault", fallback: .apple)
            self.startTime = nil
            self.alertMessage = nil
            self.exportStatusMessage = nil
            self.processedCount = 0
            self.totalCount = 0
            self.hasStarted = false
            self.loadTotalCount = 0
            self.loadedCount = 0
            self.loadingComplete = false
            self.exitCondition = "X"
            self.interruptRequested = false
            self.processingStatus = ProcessingStatus.notstarted
        }
        mutating func reset(){
            self.appleProgress = Progress(totalUnitCount: 1)
            self.startTime = nil
            self.alertMessage = nil
            self.exportStatusMessage = nil
            self.processedCount = 0
            self.totalCount = 0
            self.hasStarted = false
            self.loadTotalCount = 0
            self.loadedCount = 0
            self.loadingComplete = false
            self.exitCondition = "X"
            self.interruptRequested = false
            self.processingStatus = ProcessingStatus.notstarted
        }

        mutating func handlePipelineErrorAlerts(error: Error){
            print(type(of: error))
            switch error {
                case let tokPieceError as PipelineError.TokPieceError:
                    alertMessage = tokPieceError.errorDescription ?? "Unknown TokPieceError "
                case let sentencePieceTokenizerError as PipelineError.SentencePieceTokenizerError:
                    alertMessage = sentencePieceTokenizerError.errorDescription ?? "Unknown SentencePieceTokenizerError"
                case let configurationError as PipelineError.ConfigurationError:
                    alertMessage = configurationError.errorDescription ?? "Unknown ConfigurationError"
                case let loadingError as PipelineError.LoadingError:
                    alertMessage = loadingError.errorDescription ?? "Unknown LoadingError"
                case let ingestionError as PipelineError.IngestionError:
                    alertMessage = ingestionError.errorDescription ?? "Unknown IngestionError"
                case let processingError as PipelineError.ProcessingError:
                    alertMessage = processingError.errorDescription ?? "Unknown ProcessingError"
                case let exportError as PipelineError.ExportError:
                    alertMessage = exportError.errorDescription ?? "Unknown ExportError"
                case let genericError as PipelineError.GenericError:
                    alertMessage = genericError.errorDescription ?? "Unknown GenericError"
                case let nsError as NSError where nsError.domain == XMLParser.errorDomain:
                    alertMessage = "XML Parsing error : No valid XML to parse"
                default:
                    alertMessage = error.localizedDescription
            }
        }
    }
    
    // sentences ::
    struct InputData{
        var allSentences: [HashableSentence]
        var builtSents: [BuiltSentHolder]
        var sentsToRetokenise: [String]
        var resentencizerOutputStrings: [String]
        init(
            allSentences: [HashableSentence]? = nil,
            builtSents: [BuiltSentHolder]? = nil,
            sentsToRetokenise: [String]? = nil,
            resentencizerOutputStrings: [String]? = nil,
        ) {
            self.allSentences = []
            self.builtSents = []
            self.sentsToRetokenise = []
            self.resentencizerOutputStrings = []
        }
        mutating func reset(){
            self.allSentences = []
            self.sentsToRetokenise = []
            self.resentencizerOutputStrings = []
        }
        mutating func fullReset(){
            self = Self()
        }
    }
    
    struct OutputData{
        var allRunOutputs: [RunOutput] = []
        var outputString: String = ""
        var runOutput: RunOutput?
        var exportContent: String = ""
        var safeHeaderAttribs: XmlHeaderAttribs = XmlHeaderAttribs()
        var outSents: [Sentence] = []
        var outErrors: [OutputError] = []
        
        mutating func reset(){
            self = Self() // reinit
        }
    }
    struct ViewSettings{
        var showLoadProgress: Bool = false
        var showProcessingProgress: Bool = false
    }
    
    // top level init
    init(
        parsingConfig: ParsingConfig = ParsingConfig(),
        inputConfig: InputConfig = InputConfig(),
        exportConfig: ExportConfig = ExportConfig(),
        progressConfig: ProgressConfig = ProgressConfig(),
        inputData: InputData = InputData(),
        outputData: OutputData = OutputData(),
        viewSettings: ViewSettings = ViewSettings()
    ) {
        self.parsingConfig = parsingConfig
        self.inputConfig = inputConfig
        self.exportConfig = exportConfig
        self.progressConfig = progressConfig
        self.inputData = inputData
        self.outputData = outputData
        self.viewSettings = viewSettings
    }
    
    // MARK: - Centralized Static Solvers
    static func resolveBool(passed: Bool?, key: String, default fallback: Bool = false) -> Bool {
        if let value = passed { return value }
        // Check if key exists, otherwise return the fallback default
        return UserDefaults.standard.object(forKey: key) != nil ? UserDefaults.standard.bool(forKey: key) : fallback
    }
    /// for strings,
    static func resolveString(passed: String?, key: String, default fallback: String = "") -> String {
        if let value = passed { return value }
        return UserDefaults.standard.string(forKey: key) ?? fallback
    }
    // Overloaded resolvers for string and Int backed enums
    static func resolveRawRep<T: RawRepresentable>(passed: T?, key: String, fallback: T) -> T where T.RawValue == String {
        if let value = passed { return value }
        
        // Try reading the raw string from UserDefaults and converting it back to the enum
        if let savedString = UserDefaults.standard.string(forKey: key),
           let enumValue = T(rawValue: savedString) {
            return enumValue
        }
        return fallback
    }
    static func resolveRawRep<T: RawRepresentable>(passed: T?, key: String, fallback: T) -> T where T.RawValue == Int {
        if let value = passed { return value }
        
        // Note: Using object(forKey:) as? Int avoids UserDefaults' default '0' bug  if the key hasn't been saved yet.
        if let savedInt = UserDefaults.standard.object(forKey: key) as? Int,
           let enumValue = T(rawValue: savedInt) {
            return enumValue
        }
        return fallback
    }
    mutating func runResetters(){
        progressConfig.reset()
        // if in manual mode, don't reset the built sentences
        switch self.inputConfig.inputFileType {
            case .manual:
                inputData.reset()
            default:
                inputData.fullReset()
        }
        outputData.reset() // full reinit
        print("Running resetters")
    }
    
    mutating func updateSelectedLanguage(){
        if inputConfig.detectLanguage {
            if let detectedLang = FileIngestionWorkflow.detectLangInFilename(inputURL:inputConfig.selectedInputFile){
                parsingConfig.selectedLanguage = detectedLang
            }
        }
    }
    mutating func processImportRequest(fileContainerModel: SourceFileContainerModel, result: Result<[URL], any Error>){
        switch result {
            case .success(let urls):
                guard let externalURL = urls.first else { return }
                
                // 1. Gain temporary sandbox access to external file
                let gotAccess = externalURL.startAccessingSecurityScopedResource()
                defer {
                    if gotAccess { externalURL.stopAccessingSecurityScopedResource() }
                }
                
                do {
                    let localURL = try SandboxImporter.importToSandbox(from: externalURL)
                    // set LOCAL sandbox URL to var in the observable class instance so everyone can see it
                    fileContainerModel.localSandboxFileURL = localURL
                    inputConfig.selectedInputFile = localURL
                    inputConfig.displayName = localURL.lastPathComponent
                    if inputConfig.matchFileNameType {
                        let currentExtension = localURL.pathExtension
                        if let success = InputFileType(rawValue: currentExtension){
                            inputConfig.inputFileType = success
                        }
                    }
                    print("Successfully ingested file to sandbox: \(localURL.path)")
                } catch {
                    print("Failed to import file to sandbox: \(error)")
                }
            case .failure(let error):
                print("File picker error: \(error.localizedDescription)")
        }
    }
    
    // what's this really looking for :: filetype -> extension -> if detect lang, :: sets RunRetokeniser, now actual file extension
    mutating func updateInputType(newFileType: InputFileType, fileContainerModel: SourceFileContainerModel){
        switch newFileType{
            case .txt:
                parsingConfig.runRetokeniser = true
            case .manual:
                parsingConfig.runRetokeniser = false
            case .conll, .xml, .xmlConll:
                if inputConfig.detectLanguage, let detectedLang = FileIngestionWorkflow.detectLangInFilename(
                    inputURL: fileContainerModel.localSandboxFileURL) {
                    parsingConfig.selectedLanguage = detectedLang
                }
        }
    }
    mutating func updateInputFileType(_ newValue: Bool, fileContainerModel: SourceFileContainerModel) {
        guard newValue,
              let detectedValue = fileContainerModel.localSandboxFileURL?.pathExtension,
              let convertedExt = InputFileType(rawValue: detectedValue.replacingOccurrences(of: ".", with: ""))
        else { return }
        inputConfig.inputFileType = convertedExt
    }
    
    mutating func addCurrentConfig(){
        let newRequest = PipelineBuildRequest(
            languageCode: parsingConfig.selectedLanguage,
            base: parsingConfig.modelArchitecture,
            treebank: parsingConfig.selectedTreebank
        )
        parsingConfig.pipelineRequests.append(newRequest)
    }
    
    var safePercent: String {
        let overallTotal = progressConfig.totalCount * parsingConfig.pipelineRequests.count
        if overallTotal == progressConfig.processedCount {
            if progressConfig.processedCount == 0 {return "0" } else { return "100"}
        } else {
            let tidyPercent = (Double(progressConfig.processedCount) / Double(overallTotal) ) * 100
            return String(format: "%.1f", tidyPercent)
        }
    }
    
    var speedInfo: ProgressBarRateData {
        var etaInternal = ""
        var rateInternal = ""
        if let unwrappedStartTime = progressConfig.startTime, progressConfig.processedCount > 0 {
            let elapsed = Date().timeIntervalSince(unwrappedStartTime)
            let rate = Double(progressConfig.processedCount) / max(elapsed, 0.001)
            let remaining = rate > 0 ? Double(progressConfig.totalCount - progressConfig.processedCount) / rate : 0
            etaInternal = String(format: "ETA %ds", Int(remaining))
            rateInternal = String(format: "%.1fit/s", rate, )
        }
        return ProgressBarRateData(eta: etaInternal, rate: rateInternal)
    }
    
    func makePipeKey() -> String {
        return [parsingConfig.modelArchitecture.keyChunk, parsingConfig.selectedLanguage.keyChunk, parsingConfig.selectedTreebank.keyChunk].joined(separator: "-")
    }
}
