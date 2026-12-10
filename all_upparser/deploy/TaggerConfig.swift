//
//  TaggerConfig.swift
//  Tagger
//
//  Created by Adam on 28/10/2026.
//  Structure containing settings, etc for tagging runs

import Foundation
import NaturalLanguage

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
    var taggingCompModel: TaggingComparisonModel
    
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
        enum FileIngestionWorkflow {
            //MARK : helper functions: get data from file, and specialloader from inside bundle
            //  1. read from file :: std read file via URL, for use outside bundle. URL -> String
            //  2. load textFromBundledFile : read file via name from inside bundle. Filename -> String
            //  3. Detect lang in filename. regex to find lang in inputfilename for view
            //  4. test instantiate pipeline.
            //  5. dump scalars : can be used to dump logits
            // 2 starting points for data ingestion in pipeline: read from inside, outside bundle
            //0 import to sandbox
            static func importToSandbox(from externalURL: URL) throws -> URL {
                let fileManager = FileManager.default
                let docsDir = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let targetURL = docsDir.appendingPathComponent(externalURL.lastPathComponent)
                
                // Remove old instance if it exists at target path
                if fileManager.fileExists(atPath: targetURL.path) {
                    try fileManager.removeItem(at: targetURL)
                }
                // Copy the file to sandbox
                try fileManager.copyItem(at: externalURL, to: targetURL)
                return targetURL
            }
            //1
            static func readFromFile(inputURL: URL?) throws -> String {
                guard let inputFile = inputURL else { throw PipelineError.GenericError.missingURL}
                do {
                    let returnString = try String(contentsOf: inputFile, encoding: .utf8)
                    return returnString
                } catch {
                    return error.localizedDescription
                }
            }
            //3
            static func detectLangInFilename(inputURL: URL?)-> Language?{
                guard let urlExists = inputURL else { return nil }
                let targetPartOfString = urlExists.lastPathComponent.lowercased()
                var langGuess: Language? = nil
                var matchCount: Int = 0
                let myMaps: [RegexLangPatternToLangMap] = [
                    RegexLangPatternToLangMap(string: #"[_\.]fr|^fr_"#, langValue: .FR),
                    RegexLangPatternToLangMap(string: #"[_\.]fro|^fro_"#, langValue: .FRO),
                    RegexLangPatternToLangMap(string: #"[_\.]frm|^frm_"#, langValue: .FRM),
                    RegexLangPatternToLangMap(string: #"[_\.]de|^de_"#, langValue: .DE),
                    RegexLangPatternToLangMap(string: #"[_\.]en|^en_"#, langValue: .EN),
                    RegexLangPatternToLangMap(string: #"[_\.]ang|^ang_"#, langValue: .ANG),
                ]
                for thisItem in myMaps {
                    if targetPartOfString.contains(thisItem.asRegex){
                        langGuess = thisItem.langValue
                        matchCount += 1
                        print("\(langGuess?.rawValue ?? "UNK") for \(targetPartOfString)")
                    }
                }
                if matchCount > 0 {
                    return langGuess
                } else {
                    return nil
                }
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
        
        enum ConLLParsingWorkflow{
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                              CoNLL parsing functions
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //  Main functions:: Bundle loads file -> String == 1 blob
            //  1. conllBlobToChunks turns blob into 1 chunk per sentence
            //  2. conllChunksToLines takes chunks and gives 1 line per token + metas
            //  3. conllLinesToSents takes tokens + metas as lines -> Sentence object with [Tokens]
            //  4. makeConllLinesFromURL runs  functions 1-2, in sequence, input== URL
            //  6. Make ConllLines runs 1-2-3, from URL, returning HashableSents to pass to Pipeline
            
            // note XML-Conll parsing needs access to these functions
            static func conllFileToHashableSentForPipeline(inputURL: URL?) throws -> [HashableSentence]{
                guard let inputFile = inputURL else {
                    throw PipelineError.GenericError.missingURL
                }
                var allSentences: [HashableSentence] = []
                let hashableTokenList: [[String]] = try makeConllLinesFromURL(inputURL: inputFile) // funct4, calls 1,2
                let intermedSents: [Sentence] = try conllLinesToSents(inputURL: inputFile, conllLines: hashableTokenList)// func3
                
                for (sentNum,sent) in intermedSents.enumerated(){
                    let TokSentVers = sent.hashableSentence
                    print("\(sentNum) :: tokCount = \(sent.conllData.count)")
                    allSentences.append(TokSentVers)
                }
                return allSentences
            }

            // sub funcs called by the orchestrator
            //3.
            static func conllLinesToSents(inputURL: URL, conllLines: [[String]]) throws -> [Sentence]{
                
                var outputSentences: [Sentence] = []
                var currentSentId: String = ""
                let inputSents = conllLines // rename for similarity to model
                for (sentNum, inputSent) in inputSents.enumerated() {
                    var currentToks: [Token] = []
                    var currentMetas: [String] = []
                    for (lineNum, inputLine) in inputSent.enumerated() {
                        // deal with metas
                        if inputLine.hasPrefix("#"){
                            if lineNum == 0 {
                                currentSentId = String(inputLine)
                            } else {
                                currentMetas.append(String(inputLine))
                            }
                        } else {
                            // deal with all non-meta
                            let lineChunks = inputLine.split(separator: "\t", omittingEmptySubsequences: true)
                            if lineChunks.count == 0 {
                                // Allow 0 or 1 chunk (empty/malformed line that resets state)
                                if !currentToks.isEmpty {
                                    let newSentenceObject = Sentence(
                                        sentID: currentSentId,
                                        conllData: currentToks,
                                        conllMetas: currentMetas
                                    )
                                    outputSentences.append(newSentenceObject)
                                    currentToks = []
                                    currentSentId = ""
                                }
                                continue
                            }
                            
                            guard lineChunks.count == 10 else {
                                let errorstring = lineChunks.count == 0 ?  "no chunks " :lineChunks.joined(separator: "<TAB>")
                                throw PipelineError.IngestionError.conllParsingError(
                                    line: String("Sent:\(sentNum + 1) line \(lineNum + 1) :: \(errorstring)"),
                                    filename: String(inputURL.lastPathComponent))
                                
                            }
                            let newTok = Token(
                                tokid: Int(lineChunks[0]) ?? 0,
                                form: String(lineChunks[1]),
                                lemma: String(lineChunks[2]),
                                upos: String(lineChunks[3]),
                                xpos: String(lineChunks[4]),
                                feats: String(lineChunks[5]),
                                head: String(lineChunks[6]),
                                deprel: String(lineChunks[7]),
                                col8: String(lineChunks[8]),
                                col9: String(lineChunks[9]),
                                subTokens: [],
                                preservedUUID: ""
                            )
                            currentToks.append(newTok)
                        }
                    }
                    
                    if !currentToks.isEmpty {
                        let newSentenceObject = Sentence(
                            sentID: currentSentId,
                            conllData: currentToks,
                            conllMetas: currentMetas
                        )
                        outputSentences.append(newSentenceObject)
                    }
                }
                return outputSentences
            }
            //4.
            static func makeConllLinesFromURL(inputURL: URL?) throws -> [[String]]{
                guard let inputURL else {
                    throw PipelineError.GenericError.missingURL
                }
                do {
                    let normalizedText = try TaggerConfig.InputConfig.FileIngestionWorkflow.readFromFile(inputURL: inputURL)
                    guard  !normalizedText.isEmpty else {
                        throw PipelineError.IngestionError.readFromSandboxError
                    }
                    
                    let sentenceChunks: [String] = conllBlobToChunks(conllBlob: normalizedText)
                    guard !sentenceChunks.isEmpty else {
                        throw PipelineError.IngestionError.conllLineIdentificationError
                    }
                    
                    let hashableTokenLists: [[String]] = conllChunksToLines(conllChunks: sentenceChunks)
                    guard !hashableTokenLists.isEmpty else {
                        throw PipelineError.IngestionError.conllChunkToLineError
                    }
                    return hashableTokenLists
                    
                } catch {
                    throw PipelineError.IngestionError.makeConllLinesFromURLError
                }
            }

            // funcs called by the subfuncs
            static func conllBlobToChunks(conllBlob: String) -> [String] {
                // iterate over chars to find boundaries between sents in rawConll : find \n# seq
                // return  : 1 string = 1 sentence, in a list
                let char1 = "\n"
                let char2 = "#"
                let chars = Array(conllBlob)
                var conllSentenceChunks: [String] = []
                var current = ""
                
                var i = 0
                while i < chars.count {
                    current.append(chars[i])
                    if String(chars[i]) == char1, i + 1 < chars.count, String(chars[i + 1]) == char2 {
                        conllSentenceChunks.append(current)
                        current = ""
                    }
                    i += 1
                }
                if !current.isEmpty {
                    conllSentenceChunks.append(current)
                }
                return conllSentenceChunks
            }
            //2.
            static func conllChunksToLines(conllChunks: [String]) -> [[String]]{
                var allSents: [[String]] = []
                for conllChunk in conllChunks{
                    let currentSent = conllChunk.components(separatedBy: "\n")
                    allSents.append(currentSent)
                }
                return allSents
            }
         }

        enum xmlConllParsingWorkflow{
            // MARK: - XML-conll parsing
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                              XML-conll parsing functions
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            
            // parse XMLconllu with XML parser, including making instance of class :: uses different parser with different output
            //1. parse xml-conll to get conll blob-pairs identical to CoNLL parsing
            static func xmlConllToIdBlobPairs(from url: URL?) throws -> [XMLConllElement] {
                guard let url = url else {
                    throw PipelineError.GenericError.missingURL
                }
                
                guard let parser = XMLParser(contentsOf: url) else {
                    throw PipelineError.IngestionError.parserCreationError(file: url)
                }
                
                let delegate = SParser()
                parser.delegate = delegate
                
                let success = parser.parse()
                
                if !success{
                    if let parserError = parser.parserError{
                        throw parserError
                    } else {
                        throw PipelineError.IngestionError.xmlParserFailure(line: 0, reason:"Unknown XML parsing error")
                    }
                }
                return delegate.results
            }
            //2. call 1. then apply CoNLL parsing functions
            static func xmlConllFileToHashableSentForPipeline(inputURL: URL?) throws -> [HashableSentence]{
                guard let inputURL else {
                    throw PipelineError.GenericError.missingURL
                }
                
                var allSentences: [HashableSentence] = []
                let conllBlobs: [XMLConllElement] = try xmlConllToIdBlobPairs(from: inputURL)
                let linesFromBlobs:[[String]] = ConLLParsingWorkflow.conllChunksToLines(conllChunks:conllBlobs.map { ($0.blob) })
                let intermedSents:[Sentence] = try ConLLParsingWorkflow.conllLinesToSents(inputURL: inputURL, conllLines: linesFromBlobs)
                allSentences.append(contentsOf: intermedSents.map {$0.hashableSentence} )
                
                return allSentences
            }
        }

        enum xmlParsingWorkflow{
            // MARK: - XML parsing
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                                  XML parsing functions
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            // 1 function with SWParser, delegate, for std xml -> hashable sent. XMLConll needs 2 steps to conllise
            static func xmlToHashableSentForPipeline(inputURL: URL?) throws  -> [HashableSentence]{
                guard let inputURL else {
                    throw PipelineError.GenericError.missingURL
                }
                
                guard let parser = XMLParser(contentsOf: inputURL) else {
                    throw PipelineError.IngestionError.parserCreationError(file: inputURL)
                }
                
                let delegate = SWParser()
                parser.delegate = delegate
                let success = parser.parse()
                
                if !success{
                    if let parserError = parser.parserError{
                        throw parserError
                    } else {
                        throw PipelineError.IngestionError.xmlParserFailure(line: 0, reason:"Unknown XML parsing error")
                    }
                }
                return delegate.results
            }
        }
        // FOundaiton + NaturalLanguage
        enum SentencizationWorkflow{
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                                  sentencization
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //MARK: sentencisation
            //func makeHashableSentFromTestToks(tempTokens: [TempToken])-> HashableSentence?{
            //    guard tempTokens.count > 0 else {return nil}
            //    var keepTokens: [String] = []
            //    for item in tempTokens{
            //        if item.form != ""{
            //            keepTokens.append(item.form)
            //        }
            //    }
            //    let returnObject = HashableSentence(id: UUID().uuidString, tokens: keepTokens, conllMetas: [])
            //    for x in returnObject.tokens{
            //        print(x)
            //    }
            //    return returnObject
            //    }

            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                                  TXT parsing functions
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //  1. blob to sents: sentencise based on custom regex Rules                     :: String -> [String] w regex
            //  2. getSentencesWithNL: sentencise with inbuilt NLTokeniser                    :: String -> [String] w nlSentencizer
            //  2b/ applySentencizingMethodToStirng                                         :: String -> [String] method :  encapsulates 1, 2
            //  3. textFileToSentStrings : read in TXT file and use 1 or 2 to sentencise    :: File -> String -> [String] : escapsulates load, 2b
            
            //  4. sentStringToHashableSents: use pipeline or func5 to tokenise                :: [String] -> [Hashable] w choose
            //  5. getTokenisedSents: use inbuilt NL tagger to tokenise                        ::[String] -> [Hashable] w pipeline
            //  6. textFileToHashableSets : use func3 to sentencise then 4 to tokenise      :: File -> Hashable
            
            //1
            static func blobToSents(blob: String,  myConfig: TaggerConfig) -> [String]{
                //        var holding: [String] = []
                // break on \.\n\n
                var test2: String
                // double linebreak to sent boundary
                
                test2 = blob.replacing(RegexStash.blobToSents.regex1){ match in "_EOS_" }
                test2 = test2.replacing(RegexStash.blobToSents.regex2){ match in "_EOS_" }
                test2 = test2.replacing(RegexStash.blobToSents.regex3){match in
                    let matchedText = match[1].substring ?? "_ERROR_"
                    let returnstring = "._EOS_\(matchedText)"
                    return returnstring
                }
                test2 = test2.replacing(RegexStash.blobToSents.overzealousPattern){ match in "U.S. " }
                
                let chunks = test2.components(separatedBy: "_EOS_")
                let validChunks = chunks.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                if myConfig.parsingConfig.verbosity.rawValue > 1 {
                    for (num, chunk) in validChunks.enumerated() {
                        print("\(num) :: \(chunk)")
                    }
                    let printArray = Array(repeating: "#", count: 133).joined(separator: "")
                    print(printArray)
                }
                return validChunks
            }
            
            //2
            static func getSentencesWithNL(text: String, myConfig: TaggerConfig)-> [String]{
                let tokenizer = NLTokenizer(unit: .sentence) // unit == sentences ::>> SENTENCISATION
                let nlLang: NLLanguage
                
                switch myConfig.parsingConfig.selectedLanguage {
                case .ANG, .EN, .ENM: nlLang = NLLanguage.english
                case .FR,.FRM, .FRO: nlLang = NLLanguage.french
                case .DE: nlLang = NLLanguage.german
                }
                if myConfig.parsingConfig.verbosity.rawValue > 1 {
                    print("sentencizing with nlSentencizer->192")
                }
                tokenizer.setLanguage(nlLang)
                tokenizer.string = text
                var sentencesOut: [String] = []
                tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex){range, _ in
                    let itemToAppend = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !itemToAppend.isEmpty  {
                        sentencesOut.append(itemToAppend)}
                    return true
                }
                if myConfig.parsingConfig.verbosity.rawValue > 1 {
                    for (num, chunk) in sentencesOut.enumerated() {
                        print("\(num) :: \(chunk)")
                    }
                    
                    let printArray = Array(repeating: "#", count: 133).joined(separator: "")
                    print(printArray)
                }
                return sentencesOut
            }
            //2b
            static func applySentencizingMethodToString(normalizedText: String,  myConfig: TaggerConfig) throws -> [String] {
                
                var sentencesAsStrings: [String] = []
                switch myConfig.parsingConfig.sentencizingMethod {
                    // use NL or custom logic to get sentences as strings from an input blob
                case .nlSentencizer:
                    // get sentences from input blob
                        if myConfig.parsingConfig.verbosity.rawValue > 1 {
                        print("sentencizing with nlSentencizer")
                    }
                    sentencesAsStrings = getSentencesWithNL(text: normalizedText, myConfig: myConfig)
                    
                case .eosMark:
                        if myConfig.parsingConfig.verbosity.rawValue > 1 {
                        print("finish code from EOS marking wiht regex")
                    }
                    
                case .custom:
                        if myConfig.parsingConfig.verbosity.rawValue > 1 {
                        print("sentencizing with custom")
                    }
                    sentencesAsStrings = blobToSents(blob: normalizedText, myConfig: myConfig)
                    
                case .naive:
                        if myConfig.parsingConfig.verbosity.rawValue > 1 {
                        print("Using naive sentencizer based on toks")
                    }
                    
                    do {
                        let toksAsStrings = try TaggerConfig.ParsingConfig.TokenisationWorkflow.applyNaiveTokenisation(language: myConfig.parsingConfig.selectedLanguage, myString: normalizedText)
                        let tempTokList: [TempToken] = toksAsStrings.map {$0.asTempToken}
                        
                        var outputSents: [String] = []
                        var currentSent: [String] = []
                        let list1 = [".", "?", "!"]
                        for (_, tok) in tempTokList.enumerated(){
                            
                            // 1. Check if it ends with any item in list1
                            if let _ = list1.first(where: { tok.form.hasSuffix($0) }) {
                                currentSent.append(tok.form)
                                outputSents.append(currentSent.joined(separator: " "))
                                currentSent = []
                                
                            }
                            // 2. Check if it ends with an actual newline (\n, NOT "\\n")
                            else if tok.form.hasSuffix("\n") {
                                // Strip the trailing newline safely
                                currentSent.append(String(tok.form.dropLast()))
                                outputSents.append(currentSent.joined(separator: " "))
                                currentSent = []
                            }
                            // 3. Check if it starts with an actual newline (\n)
                            else if tok.form.hasPrefix("\n") {
                                // Strip the leading newline safely
                                currentSent.append(String(tok.form.dropFirst()))
                                outputSents.append(currentSent.joined(separator: " "))
                                currentSent = []
                            }
                            // 4. Default fallback action
                            else {
                                currentSent.append(tok.form)
                            }
                        }
                        
                        if currentSent != []{
                            outputSents.append(currentSent.joined(separator: " "))
                        }
                        sentencesAsStrings = outputSents//filter here ???
                        return sentencesAsStrings
                    } catch {
                        throw error
                    }
                }
                return sentencesAsStrings
            }
            
            //3
            static func textFileToSentStrings(myConfig: TaggerConfig) throws -> [String]{
                guard let _ = myConfig.inputConfig.selectedInputFile else {
                    print("guard let failed loading form file")
                    return []
                }
                if myConfig.parsingConfig.verbosity.rawValue > 1 {
                    print("running text file to sent strings function")
                }
                let inputString = try TaggerConfig.InputConfig.FileIngestionWorkflow.readFromFile(inputURL: myConfig.inputConfig.selectedInputFile)
                guard !inputString.isEmpty else {
                    throw PipelineError.LoadingError.fileLoadError
                }
                do {
                    let normalizedText = inputString.replacingOccurrences(of: "\\n", with: "\n").replacingOccurrences(of: "\\t", with: "\t")
                    if myConfig.parsingConfig.verbosity.rawValue > 1 {
                        print("first let success")
                    }
                    let sentencesAsString = try applySentencizingMethodToString(normalizedText: normalizedText, myConfig: myConfig)
                    return sentencesAsString
                }
            }
            
            static func desentenciseAndResentencise(sentsToDiscard: [HashableSentence], myConfig: TaggerConfig) throws -> [String]{
                
                let initialString = (sentsToDiscard.map {$0.detokenised}).joined(separator: " ")
                let normalizedText = initialString.replacingOccurrences(of: "\\n", with: "\n").replacingOccurrences(of: "\\t", with: "\t")
                let resentencizerOutputStrings = try applySentencizingMethodToString(normalizedText: normalizedText, myConfig: myConfig)
                return resentencizerOutputStrings
            }
            
            static func ingestSentEncapsulator(
                myConfig: TaggerConfig,
                pipeline: PipelineHelper
            ) throws -> [HashableSentence] {
                
                // need to filter sentences that are over len acceptable
                var allSentences: [HashableSentence] = []
                switch myConfig.inputConfig.inputFileType {
                case .conll:
                    // resentencise internally in this function if set
                        allSentences = try TaggerConfig.ParsingConfig.ConLLParsingWorkflow.conllFileToHashableSentForPipeline(
                        inputURL: myConfig.inputConfig.selectedInputFile
                    )
                case .manual:
                    let myBuiltSents = myConfig.inputData.builtSents
                        allSentences = myBuiltSents.compactMap {$0.tempToks.toHashableSent()}
                    
                case .xml:
                    // resentencise internally in this function if set
                        allSentences = try TaggerConfig.ParsingConfig.xmlParsingWorkflow.xmlToHashableSentForPipeline(
                        inputURL: myConfig.inputConfig.selectedInputFile
                    )
                case .xmlConll:
                    // resentencise internally in this function if set
                        allSentences = try TaggerConfig.ParsingConfig.xmlConllParsingWorkflow.xmlConllFileToHashableSentForPipeline(
                        inputURL: myConfig.inputConfig.selectedInputFile
                    )
                case .txt:
                    // this uses NaturalLanguage tagger as a sentenciser or custom ruleset (not yet written to sentencize blobs of text
                        allSentences = try TaggerConfig.ParsingConfig.TokenisationWorkflow.textFileToHashableSents(myConfig: myConfig, pipeline: pipeline)
                        if myConfig.parsingConfig.verbosity.rawValue > 0 {
                        print("Mode a: \(allSentences.count) sents ")
                    }
                }
                return allSentences //.filter {$0.tokens.count < maxSentLenForPipe }
            }
            static func ingestSentences(currentStatus: String, myConfig: TaggerConfig, pipeline: PipelineHelper) throws -> [HashableSentence]{
                do {
                    return try SentencizationWorkflow.ingestSentEncapsulator(myConfig: myConfig, pipeline: pipeline)
                } catch {
                    print("noSentencesLoaded in func 605")
                    throw PipelineError.IngestionError.noSentencesLoaded
                }
            }
        }

        enum TokenisationWorkflow{
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //6 coordinator
            static func textFileToHashableSents(myConfig: TaggerConfig, pipeline: PipelineHelper
            ) throws -> [HashableSentence]{
                var internalSentList: [HashableSentence] = []
                
                let sentencesAsStrings = try SentencizationWorkflow.textFileToSentStrings(
                    myConfig: myConfig
                )
                //    print("Got sents as strings")
                internalSentList = try stringSentsToHashableSents(myConfig: myConfig,
                                                                  sents: sentencesAsStrings,
                                                                  pipeline: pipeline
                )
                //    print("got internal sentlist")
                
                internalSentList = internalSentList.filter { sentence in
                    // keep only sentences that have at 1+ tokens with non whitespace chars
                    let hasValidContent = sentence.tokens.contains { token in
                        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
                        return !trimmed.isEmpty
                    }
                    return hasValidContent
                }
                return internalSentList
            }

            //                                                  Tokenisation functions
            // 1, 2, . :: String -> [String]
            // 3,4 :: [String] -> [HashableSent]
            // 5. ::->> AttributedString

            //1.
            static func applyNaiveTokenisation(language: Language, myString: String) throws -> [String]{
                guard ![.DE, .ANG].contains(language) else {
                    throw PipelineError.ConfigurationError.languageMethodConflict(language: language)
                }
                
                do {
                    let input: String = myString
                    //    var outputStrings: [String] = []
                    var step1: [Substring] = []
                    if [.FR, .FRO, .FRM].contains(language) {
                        
                        let replacements: [String: String] = [
                            "jourd'hui": "jourdhui",
                            "rud'homm": "rudhomm",
                            "'":"' "
                        ]
                        let unreplacements: [String: String] = [
                            "jourdhui": "jourd'hui",
                            "rudhomm": "rud'homm"
                        ]
                        
                        let unreplacePattern = unreplacements.keys.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
                        let regexUnreplace = try! Regex(unreplacePattern)
                        
                        let literalPattern = replacements.keys.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
                        let fullPattern = "(\(literalPattern))|([.?!]$)|([,;:])"
                        let regex = try! Regex(fullPattern)
                        
                        let frResult = myString.replacing(regex) { match in
                            let matchedText = String(match.0)
                            if matchedText == "." && match.0 == myString.suffix(1) {
                                return " ."
                            }
                            if let replacement = replacements[matchedText] {
                                return replacement
                            }
                            // must be punctuation needing a leading space
                            return " " + matchedText
                        }
                        var preSplit = frResult.replacingOccurrences(of: "  ", with: " ")
                        
                        preSplit = preSplit.replacing(regexUnreplace) { match in
                            unreplacements[String(match.0)] ?? String(match.0)
                        }
                        step1 = preSplit.split(whereSeparator: { $0 == " " })
                    }
                    
                    if language == .EN {
                        step1 = input.split(whereSeparator: { $0 == " "})
                    }
                    
                    return step1.map {String($0)}
                } catch {
                    throw PipelineError.IngestionError.retokenisationError
                }
            }
            
            //2 ultra simple tokenisation : spaces = only boundary
            static func applySimplexTokenisation(inputText: String) -> [String] {
                
                let tokensRaw = inputText.split(separator: " ")
                var tidyTokens: [String] = []
                for token in tokensRaw {
                    if token != ""{
                        tidyTokens.append(String(token))
                    }
                }
                return tidyTokens
            }
            
            //3 -- this is a tokenisation function :: tokenise wiht NL
            static func getTokenisedSentences(sents: [String], myConfig: TaggerConfig) -> [HashableSentence]{
                let tagger = NLTagger(tagSchemes: [.tokenType]) // unit == tokenType ::>> TOKENISATION
                let nlLang: NLLanguage
                switch myConfig.parsingConfig.selectedLanguage {
                    case .ANG, .ENM, .EN: nlLang = NLLanguage.english
                case .FR, .FRM, .FRO: nlLang = NLLanguage.french
                case .DE: nlLang = NLLanguage.german
                }
                var sentsOut: [HashableSentence] = []
                
                for (snum, sent) in sents.enumerated() {
                    tagger.string = sent
                    let myRange = sent.startIndex..<sent.endIndex
                    tagger.setLanguage(nlLang, range: myRange)
                    
                    var currentToks: [String] = []
                    tagger.enumerateTags(in: myRange, unit: .word, scheme: .tokenType, options: []){tag, range  in
                        let newToken = String(sent[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                        if !newToken.isEmpty  {
                            currentToks.append(newToken)
                        }
                        return true
                    }
                    let doneSent = HashableSentence(id: String(snum), tokens: currentToks, conllMetas: [], uuidList: [])
                    sentsOut.append(doneSent)
                }
                if myConfig.parsingConfig.verbosity.rawValue > 1 {
                    for sent in sentsOut{
                        let printArray = Array(repeating: "#", count: 133).joined(separator: "")
                        print(printArray)
                        //            print("Sent :: \(sent.sentNum)")
                        for (tnum, token) in sent.tokens.enumerated() {
                            print("[\(tnum)]\t: \(token)")
                        }
                    }
                }
                return sentsOut
            }
            
            //4
            static func stringSentsToHashableSents(myConfig: TaggerConfig, sents: [String], pipeline: PipelineHelper) throws -> [HashableSentence]{
                
                var internalSentList: [HashableSentence] = []
                switch myConfig.parsingConfig.tokenizingMethod {
                    case .custom, .manual, .skip:
                        if myConfig.parsingConfig.verbosity.rawValue > 1 {
                            print("using custom rules:: need to get Swift version of rules……")
                        }
                        break
                        
                    case .nltokeniser:
                        if myConfig.parsingConfig.verbosity.rawValue > 1 {
                            print("calling getTokSents @ line 85")
                            print("nltokeniser")
                        }
                        internalSentList = getTokenisedSentences(sents: sents, myConfig: myConfig)
                        
                    case .trained:
                        switch myConfig.parsingConfig.modelArchitecture {
                            case .distilbert, .camembert, .camembertav2, .roberta, .rnn:
                                throw PipelineError.ConfigurationError.architectureConflict("string")
                            case .cnnBiLSTM:
                                // retokenize everything with model
                                if myConfig.parsingConfig.verbosity.rawValue > 1 {
                                    print("sentencizing with trained")
                                }
                                if let success = pipeline as? CNNBiLSTMPipeline {
                                    for sentence in sents {
                                        let tokenisedSent = try success.tokenize(sentence)
                                        internalSentList.append(contentsOf: tokenisedSent)
                                    }
                                }
                        }
                }
                return internalSentList
            }
        }

    }
    
    @Observable
    class TaggingComparisonModel {
        var resultSet: [ComparisonElement] = []
        var selectedGridOption: ComparisonGridOption = .pos
        var runPair: [RunOutput] = []
        
        func processRunPair() -> [ComparisonElement] {
            
            guard let run1: RunOutput = runPair.first, let run2: RunOutput = runPair.last else {
                return []
            }
            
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
    }

    struct ExportConfig{
        var fileName: String
        var targetFolderURL: URL?
        var selectedExportFormat: ExportFormat
        var additionalExportFormat: ExportFormat
        var xmlAuthorName: String
        var xmlTitle: String
        var includeConllSentIdLine: Bool
        var includeConllSentText: Bool
        var getsubtokens: Bool
        var isSelectingFolder: Bool
        var isProcessing: Bool
        var savedURL: URL?
        init(
            fileName: String? = nil,
            targetFolderURL: URL? = nil,
            selectedExportFormat: ExportFormat? = nil,
            xmlAuthorName: String? = nil,
            xmlTitle: String? = nil,
            includeConllSentIdLine: Bool? = nil,
            includeConllSentText: Bool? = nil,
            getsubtokens: Bool? = nil,
            isSelectingFolder: Bool? = nil,
            isProcessing: Bool? = nil
        ) {
            self.fileName = TaggerConfig.resolveString(passed: fileName, key: "fileName") == "" ? GeneralOutputMakingWorkflow.makeFilename() : TaggerConfig.resolveString(passed: fileName, key: "fileName")
            self.targetFolderURL = PipelineServices.ExporterService.resolveDefaultBookmark()
            self.selectedExportFormat = TaggerConfig.resolveRawRep(passed: selectedExportFormat, key: "selectedExportFormatDefault", fallback: .xml )
            self.additionalExportFormat = ExportFormat.conll
            self.xmlAuthorName = TaggerConfig.resolveString(passed: xmlAuthorName, key: "xmlAuthorDefault" )
            self.xmlTitle = TaggerConfig.resolveString(passed: xmlTitle, key: "xmlTitleDefault")
            self.includeConllSentIdLine = TaggerConfig.resolveBool(passed: includeConllSentIdLine, key: "includeConllSentIdLineDefault", default: true )
            self.includeConllSentText = TaggerConfig.resolveBool(passed: includeConllSentText, key: "includeConllSentTextDefault", default: true )
            self.getsubtokens = TaggerConfig.resolveBool(passed: getsubtokens, key: "getsubtokensDefault", default: true )
            self.isSelectingFolder = false
            self.isProcessing = false
        }
        
        enum GeneralOutputMakingWorkflow{
            // MARK: - Agnostic output making
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                                 Agnostic output making functions
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            static func makeExportContent(headers: XmlHeaderAttribs, sents: [Sentence], exportFormat: ExportFormat, includeConllSentText: Bool, processingStatus: ProcessingStatus)-> String{
                    var returnString: String = ""
                    switch exportFormat{
                    case .conll, .conllTxt:
                        returnString = sents.generateExportText()
                    case .conllTidy:
                        returnString = sents.generateExportTextTidy()
                    case .xml, .xmlConll:
                        returnString = XMLMakingWorkflow.sentListToXML(headers: headers, sents: sents, exportFormat: exportFormat, includeConllSentText: includeConllSentText, processingStatus: processingStatus)
                    }
                    return returnString
                }
            static func makeFilename() -> String {
                return String(UUID().uuidString.prefix(6))
            }
        }

        enum XMLMakingWorkflow{
            // MARK: - XML making
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                                  XML-making functions :: called in agnostic function
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //1. make safe header attributes
            //2. Make XML string from list of sentences with output of 1, 2
            
            static func makeSafeHeaderAttribs(myConfig: TaggerConfig, pipelineRequest:PipelineBuildRequest ,fileContainerModel: SourceFileContainerModel) -> XmlHeaderAttribs {
                let xmlSafeXMLAuthor = myConfig.exportConfig.xmlAuthorName.xmlEscaped != "" ? myConfig.exportConfig.xmlAuthorName.xmlEscaped : "author_unknown"
                let xmlSafeXMLTitle = myConfig.exportConfig.xmlTitle.xmlEscaped != "" ? myConfig.exportConfig.xmlTitle.xmlEscaped : "title"
                
                let xmlSafeLang = pipelineRequest.languageCode.displayName.lowercased()
                let xmlsafeTreebank = pipelineRequest.treebank.short.xmlEscaped
                let formatter = DateFormatter()
                formatter.dateFormat = "y-MM-dd HH:mm"
                formatter.locale = Locale(identifier: "en_US_POSIX")
                let dateString = formatter.string(from:Date())
                let xmlsafeDate = dateString.xmlEscaped
                
                let xmlsafeSourceFile = fileContainerModel.localSandboxFileURL?.path().xmlEscaped ?? "unk"
                let runID = UUID().uuidString
                let xmlsafeExitCondition = myConfig.progressConfig.exitCondition.xmlEscaped
                let xmlSafeInterruptRequested = String(myConfig.progressConfig.interruptRequested).xmlEscaped
                let xmlSafeMaxPipelineStep = myConfig.parsingConfig.maxPipelineStep.title.xmlEscaped
                let xmlSafeRunRetokeniser = String(myConfig.parsingConfig.runRetokeniser).xmlEscaped
                let xmlSafeTokenizingMethod = myConfig.parsingConfig.tokenizingMethod.rawValue.xmlEscaped
                let xmlSafeSentencizingMethod = myConfig.parsingConfig.sentencizingMethod.rawValue.xmlEscaped
                let xmlSafeArchitecture = pipelineRequest.base
                let outputStruct = XmlHeaderAttribs(
                    xmlTitle: xmlSafeXMLTitle,
                    xmlAuthorName: xmlSafeXMLAuthor,
                    lang: xmlSafeLang,
                    treebank: xmlsafeTreebank,
                    taggingDate: xmlsafeDate,
                    sourceFile: xmlsafeSourceFile,
                    runID: runID,
                    maxPipelineStep: xmlSafeMaxPipelineStep,
                    modelArchitecture: xmlSafeArchitecture,
                    runRetokeniser: xmlSafeRunRetokeniser,
                    tokenizingMethod: xmlSafeTokenizingMethod,
                    sentencizingMethod: xmlSafeSentencizingMethod,
                    maxWords: String(myConfig.parsingConfig.maxWords),
                    maxSeqLen: String(myConfig.parsingConfig.maxSeqLen),
                    exitCondition: xmlSafeInterruptRequested,
                    interruptRequested: xmlsafeExitCondition
                )
                return outputStruct
            }
            
            static func sentListToXML(headers: XmlHeaderAttribs, sents: [Sentence], exportFormat: ExportFormat, includeConllSentText: Bool, processingStatus: ProcessingStatus) -> String {
                let safeHeaderAttribs = headers
                let sentences = sents
                let sentCount = String(sentences.count)
                let tokCount = String(sentences.generateTokCount())
                var outputStore: [String] = []
                
                let xmlHeader = """
                <?xml version="1.0" encoding="utf-8"?>
                  <TEI.2>
                  <teiHeader>
                    <fileDesc>
                    <titleStmt>
                    <title>\(safeHeaderAttribs.xmlTitle)</title>
                    <author>\(safeHeaderAttribs.xmlAuthorName)</author>
                    </titleStmt>
                    <publicationStmt>
                    <publisher />
                    <date />
                    <pubDate />
                        <sourceDesc 
                            model="\(safeHeaderAttribs.lang.lowercased())"
                            treebank="\(safeHeaderAttribs.treebank)"
                            tagging_date="\(safeHeaderAttribs.taggingDate)"
                            sourcefile="\(safeHeaderAttribs.sourceFile)"
                            runID="\(safeHeaderAttribs.runID)"
                            maxPipelineStep="\(safeHeaderAttribs.maxPipelineStep)"
                            modelArchitecture="\(safeHeaderAttribs.modelArchitecture)"
                            runRetokeniser="\(safeHeaderAttribs.runRetokeniser)"
                            tokenizingMethod="\(safeHeaderAttribs.tokenizingMethod)"
                            sentencizingMethod="\(safeHeaderAttribs.sentencizingMethod)"
                            maxWords="\(safeHeaderAttribs.maxWords)"
                            maxSeqLen="\(safeHeaderAttribs.maxSeqLen)"
                            sentCount="\(sentCount)"
                            tokenCount="\(tokCount)"
                            exitCondition="\(processingStatus.exitStatus)"
                            interruptRequested="\(processingStatus.interruptRequested)">
                        </sourceDesc>
                    </fileDesc>
                    <profileDesc>
                        <langUsage>
                        <language ident="\(safeHeaderAttribs.lang)"/>
                        </langUsage>
                    <textDesc thema=\"\" type="unk" sub_genre=\"\" />
                    </profileDesc>
                </teiHeader>
                <text>
                <body>
                <p>        
                """
                let xmlFooter = """
                </p>
                </body>
                </text>
                </TEI.2>
                """
                
                outputStore.append(xmlHeader)
                for sentence in sentences {
                    let addConllMetas: Bool = true
                    if addConllMetas{
                        outputStore.append(contentsOf: sentence.conllMetas)
                    }
                    outputStore.append(sentence.makeXMLsent(
                        exportFormat: exportFormat,
                        includeConllSentText: includeConllSentText
                    )
                    )
                }
                outputStore.append(xmlFooter)
                let returnItem = outputStore.joined(separator: "\n")
                //        print("returnItem 937 count = \(returnItem.count)")
                return returnItem
                
            }
            
            static func makeSentDictionaryHeader(sentNum: Int, tokNum: Int, safeHeaderAttribs: XmlHeaderAttribs, processingStatus: ProcessingStatus)-> String{
                
                let xmlHeader = """
                <?xml version="1.0" encoding="utf-8"?>
                <TEI.2>
                <teiHeader>
                <fileDesc>
                <titleStmt>
                <title>\(safeHeaderAttribs.xmlTitle)</title>
                <author>\(safeHeaderAttribs.xmlAuthorName)</author>
                </titleStmt>
                <publicationStmt>
                <publisher />
                <date />
                <pubDate />
                <sourceDesc 
                    model="multi"
                    treebank="multi"
                    tagging_date="\(safeHeaderAttribs.taggingDate)"
                    sourcefile="\(safeHeaderAttribs.sourceFile)"
                    runID="\(safeHeaderAttribs.runID)"
                    maxPipelineStep="\(safeHeaderAttribs.maxPipelineStep)"
                    modelArchitecture="multi"
                    runRetokeniser="multi"
                    tokenizingMethod="\(safeHeaderAttribs.tokenizingMethod)"
                    sentencizingMethod="\(safeHeaderAttribs.sentencizingMethod)"
                    maxWords="\(safeHeaderAttribs.maxWords)"
                    maxSeqLen="\(safeHeaderAttribs.maxSeqLen)"
                    sentCount="\(sentNum)"
                    tokenCount="\(tokNum)"
                    exitCondition="\(processingStatus.exitStatus)"
                    interruptRequested="\(processingStatus.interruptRequested)">
                </sourceDesc>
                </fileDesc>
                <profileDesc>
                <langUsage>
                <language ident="\(safeHeaderAttribs.lang)"/>
                </langUsage>
                <textDesc thema=\"\" type="unk" sub_genre=\"\" />
                </profileDesc>
                </teiHeader>
                <text>
                <body>
                <p>        
                """
                return xmlHeader
            }
        }

        enum WritingWorkflow{
            // MARK: - Writing
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            //                                                  Writing to file functions
            //----------------------------------------------------------------------------------------------------------------------------
            //----------------------------------------------------------------------------------------------------------------------------
            // 1. Write stirng to location : as used in main version.
            // 2. Run write coordinator :: run 3  with diff outputs then 4. No longer used
            // 3. write string dump :: write string to named files on macOS AND iOS device ; No longer used
            // 4. writtoFile ; No longer used
            // write string to location
            static func saveFileToChosenLocation(
                myConfig: TaggerConfig,
                exportContent: String,
                pipelineRequest: PipelineBuildRequest,
                runID: String,
                processingStatus: ProcessingStatus,
                additional: AdditionalExportParams? = nil
            ) -> RunMetas{
                var savedURL: URL?
                var exportStatusMessage: String
                //        print("@line1046, maxLenWords == \(myConfig.parsingConfig.maxWords) and max SeqLen == \(myConfig.parsingConfig.maxSeqLen)")
                var updatedExportFormat: ExportFormat = myConfig.exportConfig.selectedExportFormat
                var updatedIncludeConllSentText: Bool = myConfig.exportConfig.includeConllSentText
                // if running an additional export, use these values passed through the optional
                if let additionalParams = additional{
                    updatedExportFormat = additionalParams.exportFormat
                    updatedIncludeConllSentText = additionalParams.includeConllSentText
                }
                
                guard let folderURL = myConfig.exportConfig.targetFolderURL else {
                    if myConfig.parsingConfig.verbosity.rawValue > 1{ print("Guard 661 fail") }
                    exportStatusMessage = "Guard failure in save file to chosen location"
                    return RunMetas(
                        runID: runID,
                        exportFormat: updatedExportFormat,
                        includeConllSentIdLine: myConfig.exportConfig.includeConllSentIdLine,
                        includeConllSentText: updatedIncludeConllSentText,
                        inputFileType: myConfig.inputConfig.inputFileType,
                        lang: pipelineRequest.languageCode.rawValue,
                        maxPipelineStep: myConfig.parsingConfig.maxPipelineStep,
                        message: exportStatusMessage,
                        outputFileName: myConfig.exportConfig.fileName,
                        processedCount: myConfig.progressConfig.processedCount,
                        runResentenciser: myConfig.parsingConfig.runResentenciser,
                        runRetokeniser: myConfig.parsingConfig.runRetokeniser,
                        safeHeaderAttribs: myConfig.outputData.safeHeaderAttribs,
                        savedURL: savedURL ??  nil,
                        selectedRetokenisationType: myConfig.parsingConfig.selectedRetokenisationType,
                        sentencizingMethod: myConfig.parsingConfig.sentencizingMethod,
                        sourceFileName: myConfig.inputConfig.displayName,
                        sourceFileURL: myConfig.inputConfig.selectedInputFile,
                        targetFolderURL: myConfig.exportConfig.targetFolderURL,
                        tokenizingMethod: myConfig.parsingConfig.tokenizingMethod,
                        totalCount: myConfig.progressConfig.totalCount,
                        treebank: pipelineRequest.treebank.short,
                        processingStatus: processingStatus,
                        unread: true
                    )
                }
                if myConfig.parsingConfig.verbosity.rawValue > 1 { print("Guard 661 pass")  }
                do {
                    print("export content inside Exporter service count == \(exportContent.count)")
                    savedURL = try PipelineServices.ExporterService.exportDataToFile(
                        exportContent: exportContent,
                        customName: "\(myConfig.exportConfig.fileName)_\(pipelineRequest.treebank.short)_\(pipelineRequest.base.keyChunk)_\(pipelineRequest.languageCode.keyChunk)_\(updatedExportFormat.rawValue)",
                        targetFolderURL: folderURL,
                        exportFormat: updatedExportFormat,
                        verbosity: myConfig.parsingConfig.verbosity
                    )
                    exportStatusMessage = "Successfully exported to"
                    if let savedURL {
                        if myConfig.parsingConfig.verbosity.rawValue > 1{ print("Line 685: \(savedURL)") }
                        exportStatusMessage += "\(savedURL.lastPathComponent)"
                        if myConfig.parsingConfig.verbosity.rawValue > 1 {print (exportStatusMessage) }
                    }
                } catch {
                    exportStatusMessage = "Export failed: \(error.localizedDescription)"
                    if myConfig.parsingConfig.verbosity.rawValue > 1{
                        print("return 690: \(exportStatusMessage)")
                    }
                }
                if myConfig.parsingConfig.verbosity.rawValue > 1 { print("return 694: ") }
                
                return RunMetas(
                    runID: runID,
                    exportFormat: myConfig.exportConfig.selectedExportFormat,
                    includeConllSentIdLine: myConfig.exportConfig.includeConllSentIdLine,
                    includeConllSentText: myConfig.exportConfig.includeConllSentText,
                    inputFileType: myConfig.inputConfig.inputFileType,
                    lang: myConfig.parsingConfig.selectedLanguage.rawValue,
                    maxPipelineStep: myConfig.parsingConfig.maxPipelineStep,
                    message: exportStatusMessage,
                    outputFileName: myConfig.exportConfig.fileName,
                    processedCount: myConfig.progressConfig.processedCount,
                    runResentenciser: myConfig.parsingConfig.runResentenciser,
                    runRetokeniser: myConfig.parsingConfig.runRetokeniser,
                    safeHeaderAttribs: myConfig.outputData.safeHeaderAttribs,
                    savedURL: savedURL,
                    selectedRetokenisationType: myConfig.parsingConfig.selectedRetokenisationType,
                    sentencizingMethod: myConfig.parsingConfig.sentencizingMethod,
                    sourceFileName: myConfig.inputConfig.displayName,
                    sourceFileURL: myConfig.inputConfig.selectedInputFile,
                    targetFolderURL: myConfig.exportConfig.targetFolderURL,
                    tokenizingMethod: myConfig.parsingConfig.tokenizingMethod,
                    totalCount: myConfig.progressConfig.totalCount,
                    treebank: myConfig.parsingConfig.selectedTreebank.short,
                    processingStatus: processingStatus,
                    unread: true,
                )
            }
            
            static func writeToFile(_ content: String, _ path: String) throws {
                let url = URL(fileURLWithPath: path)
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                try content.write(to: url, atomically: true, encoding: .utf8)
                print("Wrote file to: \(url)")
            }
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
        var taggingInProgress: Bool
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
            taggingInProgress: Bool? = nil,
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
            self.taggingInProgress = false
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
            self.taggingInProgress = false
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
        //        enum PrintWorkflow{ isn't an enum anymore
        //    // MARK: - Printing
        //    //----------------------------------------------------------------------------------------------------------------------------
        //    //----------------------------------------------------------------------------------------------------------------------------
        //    //                                                  Print to console : for dev
        //    //----------------------------------------------------------------------------------------------------------------------------
        //    //----------------------------------------------------------------------------------------------------------------------------
        //    //1. print JSON errror info to console
        //    // 2. Print from print to conllSents to console, specific macOS file
        //    // 3. print conll form of sentences on output, before calling mainActor
        //    //1.
            static func printJSONError(_ error: Error) {
                let nsError = error as NSError
                print("Domain:", nsError.domain)
                print("Code:", nsError.code)
                if let debug = nsError.userInfo["NSDebugDescription"] {
                    print("Debug:", debug)
                }
                if let path = nsError.userInfo["NSJSONSerializationErrorIndex"] {
                    print("Index:", path)
                }
            }
        //
        //    //3
        //    //MARK: Uses Swiftui:: Binding
        mutating func dumpDetailsForRunExplicit(myConfig: TaggerConfig, taggingInProgress: Bool) throws  {
            guard myConfig.outputData.outSents.count > 0 else {
                self.taggingInProgress = false
                throw PipelineError.ProcessingError.noRunOutput
            }
            
            if myConfig.parsingConfig.verbosity.rawValue > 1 {
                print("Printing conllRaw")
                print(myConfig.outputData.outSents.generateXMLsentences())
                print(myConfig.outputData.outSents.generateExportText())
                if let printPath = myConfig.exportConfig.targetFolderURL?.path(){
                    print(printPath)
                } else {
                    print("Problem with print path from URL 274")
                }
                print("output name = \(myConfig.exportConfig.fileName)")
                print("Main actor done, running function 277")
            }
        }
        //not called
        static func dumpScalars(_ text: String, maxChars: Int = 50) {
            // called in runTest() function
            for scalar in text.unicodeScalars.prefix(maxChars) {
                print("\(scalar) -> \(scalar.value)")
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
        viewSettings: ViewSettings = ViewSettings(),
        taggingCompModel: TaggingComparisonModel = TaggingComparisonModel()
    ) {
        self.parsingConfig = parsingConfig
        self.inputConfig = inputConfig
        self.exportConfig = exportConfig
        self.progressConfig = progressConfig
        self.inputData = inputData
        self.outputData = outputData
        self.viewSettings = viewSettings
        self.taggingCompModel = taggingCompModel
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
    
    // mutating funcs ::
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
    
    mutating func retokenisationEncapsulator(myConfig: TaggerConfig, pipeline: PipelineHelper, taggingInProgress: Bool) throws -> [HashableSentence]{
            
            var sentencesAsStrings: [String] = []
            
            if myConfig.parsingConfig.runResentenciser {
                sentencesAsStrings = myConfig.inputData.resentencizerOutputStrings
            } else {
                for sent in myConfig.inputData.allSentences{
                    sentencesAsStrings.append(sent.detokenised)
                }
            }
            
            let retokenisedSents = try TaggerConfig.ParsingConfig.TokenisationWorkflow.stringSentsToHashableSents(
                myConfig: myConfig,
                sents: sentencesAsStrings,
                pipeline: pipeline
            )
            
            guard !retokenisedSents.isEmpty else {
                progressConfig.taggingInProgress = false
                throw PipelineError.IngestionError.retokenisationError
            }
            return retokenisedSents
        }
    
    mutating func updateSelectedLanguage(){
        if inputConfig.detectLanguage {
            if let detectedLang = TaggerConfig.InputConfig.FileIngestionWorkflow.detectLangInFilename(inputURL:inputConfig.selectedInputFile){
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
                    let localURL = try InputConfig.FileIngestionWorkflow.importToSandbox(from: externalURL)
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
                if inputConfig.detectLanguage, let detectedLang = TaggerConfig.InputConfig.FileIngestionWorkflow.detectLangInFilename(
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
    
    enum PostPipelineWorkflow {
        //----------------------------------------------------------------------------------------------------------------------------
        //                                                  encapsulation of run inputs, outputs
        //----------------------------------------------------------------------------------------------------------------------------
        //----------------------------------------------------------------------------------------------------------------------------
        //MARK: settings updaters
        //MARK: Uses Swiftui:: Bindable
        static func makeTidyRunOutput(myConfig: TaggerConfig, pipelineRequest: PipelineBuildRequest, model: AppModel ) -> RunOutput {

            var newRunNumber: Int = model.mainViewParams.runNum
            newRunNumber += 1
            model.mainViewParams.runNum = newRunNumber
            let runID = myConfig.outputData.safeHeaderAttribs.runID
            let processingStatus = myConfig.progressConfig.processingStatus
            let exportContent = TaggerConfig.ExportConfig.GeneralOutputMakingWorkflow.makeExportContent(
                headers: myConfig.outputData.safeHeaderAttribs,
                sents: myConfig.outputData.outSents,
                exportFormat: myConfig.exportConfig.selectedExportFormat,
                includeConllSentText: myConfig.exportConfig.includeConllSentText,
                processingStatus: processingStatus
            )
    //        print("export content as made @ 1228 :: count == \(exportContent.count)")
    //        print("@lin819, maxLenWords == \(myConfig.parsingConfig.maxWords) and max SeqLen == \(myConfig.parsingConfig.maxSeqLen)")
            let runData: RunData = RunData(
                runID: runID,
                sents: myConfig.outputData.outSents,
                exportContent: exportContent
            )
            
            let runMetas = TaggerConfig.ExportConfig.WritingWorkflow.saveFileToChosenLocation(
                myConfig: myConfig,
                exportContent: exportContent,
                pipelineRequest: pipelineRequest,
                runID: runID,
                processingStatus: processingStatus
            )
            
            let runOutput = RunOutput(
                num: newRunNumber,
                runID: runID,
                runData: runData,
                runMetas: runMetas
            )
            return runOutput
        }
        
        static func postprocessSentence(sentence: HashableSentence, parsedTokens: [Token] )->Sentence{
            let mySent: Sentence = Sentence(
                sentID: sentence.id,
                conllData: parsedTokens,
                conllMetas:  []
            )
            return mySent
        }
        
        static func postprocessErrorSent(sentResult: OnSentResult) -> OutputError {
            let errorType = sentResult.resultType
            let sentence = sentResult.sentence
            var tokCount: Int
            var subTokCount: Int
            
            switch errorType {
            case .empty:
                tokCount = 0
                subTokCount = 0
            case .tooManyWords:
                tokCount = sentence.tokens.count
                subTokCount = -1
            case .tooManySubtoks, .success:
                tokCount = sentence.tokens.count
                subTokCount = sentResult.subtokCount
            case .otherError:
                tokCount = sentence.tokens.count > 0 ? sentence.tokens.count : -2
                subTokCount = sentResult.subtokCount > 0 ? sentResult.subtokCount : -2
            }
            
            return OutputError(
                sentence: sentence,
                tokCount: tokCount,
                subtokCount: subTokCount,
                errorType: errorType
            )
        }
    }
}
