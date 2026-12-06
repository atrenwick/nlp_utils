//
//  functions.swift
//  Tagger
//
//  Created by Adam on 06/09/2026.

//import Foundation
import NaturalLanguage
import SwiftUI
//----------------------------------------------------- FOundation only ------------------------------------------------

//enum FileIngestionWorkflow {
//    //MARK : helper functions: get data from file, and specialloader from inside bundle
//    //  1. read from file :: std read file via URL, for use outside bundle. URL -> String
//    //  2. load textFromBundledFile : read file via name from inside bundle. Filename -> String
//    //  3. Detect lang in filename. regex to find lang in inputfilename for view
//    //  4. test instantiate pipeline.
//    //  5. dump scalars : can be used to dump logits
//    // 2 starting points for data ingestion in pipeline: read from inside, outside bundle
//    //1
//    static func readFromFile(inputURL: URL?) throws -> String {
//        guard let inputFile = inputURL else { throw PipelineError.GenericError.missingURL}
//        do {
//            let returnString = try String(contentsOf: inputFile, encoding: .utf8)
//            return returnString
//        } catch {
//            return error.localizedDescription
//        }
//    }
//    //3
//    static func detectLangInFilename(inputURL: URL?)-> Language?{
//        guard let urlExists = inputURL else { return nil }
//        let targetPartOfString = urlExists.lastPathComponent.lowercased()
//        var langGuess: Language? = nil
//        var matchCount: Int = 0
//        let myMaps: [RegexLangPatternToLangMap] = [
//            RegexLangPatternToLangMap(string: #"[_\.]fr|^fr_"#, langValue: .FR),
//            RegexLangPatternToLangMap(string: #"[_\.]fro|^fro_"#, langValue: .FRO),
//            RegexLangPatternToLangMap(string: #"[_\.]frm|^frm_"#, langValue: .FRM),
//            RegexLangPatternToLangMap(string: #"[_\.]de|^de_"#, langValue: .DE),
//            RegexLangPatternToLangMap(string: #"[_\.]en|^en_"#, langValue: .EN),
//            RegexLangPatternToLangMap(string: #"[_\.]ang|^ang_"#, langValue: .ANG),
//        ]
//        for thisItem in myMaps {
//            if targetPartOfString.contains(thisItem.asRegex){
//                langGuess = thisItem.langValue
//                matchCount += 1
//                print("\(langGuess?.rawValue ?? "UNK") for \(targetPartOfString)")
//            }
//        }
//        if matchCount > 0 {
//            return langGuess
//        } else {
//            return nil
//        }
//    }
//}
//
//enum ConLLParsingWorkflow{
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //                                              CoNLL parsing functions
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //  Main functions:: Bundle loads file -> String == 1 blob
//    //  1. conllBlobToChunks turns blob into 1 chunk per sentence
//    //  2. conllChunksToLines takes chunks and gives 1 line per token + metas
//    //  3. conllLinesToSents takes tokens + metas as lines -> Sentence object with [Tokens]
//    //  4. makeConllLinesFromURL runs  functions 1-2, in sequence, input== URL
//    //  6. Make ConllLines runs 1-2-3, from URL, returning HashableSents to pass to Pipeline
//    
//    // note XML-Conll parsing needs access to these functions
//    static func conllFileToHashableSentForPipeline(inputURL: URL?) throws -> [HashableSentence]{
//        guard let inputFile = inputURL else {
//            throw PipelineError.GenericError.missingURL
//        }
//        var allSentences: [HashableSentence] = []
//        let hashableTokenList: [[String]] = try makeConllLinesFromURL(inputURL: inputFile) // funct4, calls 1,2
//        let intermedSents: [Sentence] = try conllLinesToSents(inputURL: inputFile, conllLines: hashableTokenList)// func3
//        
//        for (sentNum,sent) in intermedSents.enumerated(){
//            let TokSentVers = sent.hashableSentence
//            print("\(sentNum) :: tokCount = \(sent.conllData.count)")
//            allSentences.append(TokSentVers)
//        }
//        return allSentences
//    }
//
//    // sub funcs called by the orchestrator
//    //3.
//    static func conllLinesToSents(inputURL: URL, conllLines: [[String]]) throws -> [Sentence]{
//        
//        var outputSentences: [Sentence] = []
//        var currentSentId: String = ""
//        let inputSents = conllLines // rename for similarity to model
//        for (sentNum, inputSent) in inputSents.enumerated() {
//            var currentToks: [Token] = []
//            var currentMetas: [String] = []
//            for (lineNum, inputLine) in inputSent.enumerated() {
//                // deal with metas
//                if inputLine.hasPrefix("#"){
//                    if lineNum == 0 {
//                        currentSentId = String(inputLine)
//                    } else {
//                        currentMetas.append(String(inputLine))
//                    }
//                } else {
//                    // deal with all non-meta
//                    let lineChunks = inputLine.split(separator: "\t", omittingEmptySubsequences: true)
//                    if lineChunks.count == 0 {
//                        // Allow 0 or 1 chunk (empty/malformed line that resets state)
//                        if !currentToks.isEmpty {
//                            let newSentenceObject = Sentence(
//                                sentID: currentSentId,
//                                conllData: currentToks,
//                                conllMetas: currentMetas
//                            )
//                            outputSentences.append(newSentenceObject)
//                            currentToks = []
//                            currentSentId = ""
//                        }
//                        continue
//                    }
//                    
//                    guard lineChunks.count == 10 else {
//                        let errorstring = lineChunks.count == 0 ?  "no chunks " :lineChunks.joined(separator: "<TAB>")
//                        throw PipelineError.IngestionError.conllParsingError(
//                            line: String("Sent:\(sentNum + 1) line \(lineNum + 1) :: \(errorstring)"),
//                            filename: String(inputURL.lastPathComponent))
//                        
//                    }
//                    let newTok = Token(
//                        tokid: Int(lineChunks[0]) ?? 0,
//                        form: String(lineChunks[1]),
//                        lemma: String(lineChunks[2]),
//                        upos: String(lineChunks[3]),
//                        xpos: String(lineChunks[4]),
//                        feats: String(lineChunks[5]),
//                        head: String(lineChunks[6]),
//                        deprel: String(lineChunks[7]),
//                        col8: String(lineChunks[8]),
//                        col9: String(lineChunks[9]),
//                        subTokens: [],
//                        preservedUUID: ""
//                    )
//                    currentToks.append(newTok)
//                }
//            }
//            
//            if !currentToks.isEmpty {
//                let newSentenceObject = Sentence(
//                    sentID: currentSentId,
//                    conllData: currentToks,
//                    conllMetas: currentMetas
//                )
//                outputSentences.append(newSentenceObject)
//            }
//        }
//        return outputSentences
//    }
//    //4.
//    static func makeConllLinesFromURL(inputURL: URL?) throws -> [[String]]{
//        guard let inputURL else {
//            throw PipelineError.GenericError.missingURL
//        }
//        do {
//            let normalizedText = try TaggerConfig.InputConfig.FileIngestionWorkflow.readFromFile(inputURL: inputURL)
//            guard  !normalizedText.isEmpty else {
//                throw PipelineError.IngestionError.readFromSandboxError
//            }
//            
//            let sentenceChunks: [String] = conllBlobToChunks(conllBlob: normalizedText)
//            guard !sentenceChunks.isEmpty else {
//                throw PipelineError.IngestionError.conllLineIdentificationError
//            }
//            
//            let hashableTokenLists: [[String]] = conllChunksToLines(conllChunks: sentenceChunks)
//            guard !hashableTokenLists.isEmpty else {
//                throw PipelineError.IngestionError.conllChunkToLineError
//            }
//            return hashableTokenLists
//            
//        } catch {
//            throw PipelineError.IngestionError.makeConllLinesFromURLError
//        }
//    }
//
//    // funcs called by the subfuncs
//    static func conllBlobToChunks(conllBlob: String) -> [String] {
//        // iterate over chars to find boundaries between sents in rawConll : find \n# seq
//        // return  : 1 string = 1 sentence, in a list
//        let char1 = "\n"
//        let char2 = "#"
//        let chars = Array(conllBlob)
//        var conllSentenceChunks: [String] = []
//        var current = ""
//        
//        var i = 0
//        while i < chars.count {
//            current.append(chars[i])
//            if String(chars[i]) == char1, i + 1 < chars.count, String(chars[i + 1]) == char2 {
//                conllSentenceChunks.append(current)
//                current = ""
//            }
//            i += 1
//        }
//        if !current.isEmpty {
//            conllSentenceChunks.append(current)
//        }
//        return conllSentenceChunks
//    }
//    //2.
//    static func conllChunksToLines(conllChunks: [String]) -> [[String]]{
//        var allSents: [[String]] = []
//        for conllChunk in conllChunks{
//            let currentSent = conllChunk.components(separatedBy: "\n")
//            allSents.append(currentSent)
//        }
//        return allSents
//    }
// }
//
//enum xmlConllParsingWorkflow{
//    // MARK: - XML-conll parsing
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //                                              XML-conll parsing functions
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    
//    // parse XMLconllu with XML parser, including making instance of class :: uses different parser with different output
//    //1. parse xml-conll to get conll blob-pairs identical to CoNLL parsing
//    static func xmlConllToIdBlobPairs(from url: URL?) throws -> [XMLConllElement] {
//        guard let url = url else {
//            throw PipelineError.GenericError.missingURL
//        }
//        
//        guard let parser = XMLParser(contentsOf: url) else {
//            throw PipelineError.IngestionError.parserCreationError(file: url)
//        }
//        
//        let delegate = SParser()
//        parser.delegate = delegate
//        
//        let success = parser.parse()
//        
//        if !success{
//            if let parserError = parser.parserError{
//                throw parserError
//            } else {
//                throw PipelineError.IngestionError.xmlParserFailure(line: 0, reason:"Unknown XML parsing error")
//            }
//        }
//        return delegate.results
//    }
//    //2. call 1. then apply CoNLL parsing functions
//    static func xmlConllFileToHashableSentForPipeline(inputURL: URL?) throws -> [HashableSentence]{
//        guard let inputURL else {
//            throw PipelineError.GenericError.missingURL
//        }
//        
//        var allSentences: [HashableSentence] = []
//        let conllBlobs: [XMLConllElement] = try xmlConllToIdBlobPairs(from: inputURL)
//        let linesFromBlobs:[[String]] = ConLLParsingWorkflow.conllChunksToLines(conllChunks:conllBlobs.map { ($0.blob) })
//        let intermedSents:[Sentence] = try ConLLParsingWorkflow.conllLinesToSents(inputURL: inputURL, conllLines: linesFromBlobs)
//        allSentences.append(contentsOf: intermedSents.map {$0.hashableSentence} )
//        
//        return allSentences
//    }
//    
//}
//
//enum xmlParsingWorkflow{
//    // MARK: - XML parsing
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //                                                  XML parsing functions
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    // 1 function with SWParser, delegate, for std xml -> hashable sent. XMLConll needs 2 steps to conllise
//    static func xmlToHashableSentForPipeline(inputURL: URL?) throws  -> [HashableSentence]{
//        guard let inputURL else {
//            throw PipelineError.GenericError.missingURL
//        }
//        
//        guard let parser = XMLParser(contentsOf: inputURL) else {
//            throw PipelineError.IngestionError.parserCreationError(file: inputURL)
//        }
//        
//        let delegate = SWParser()
//        parser.delegate = delegate
//        let success = parser.parse()
//        
//        if !success{
//            if let parserError = parser.parserError{
//                throw parserError
//            } else {
//                throw PipelineError.IngestionError.xmlParserFailure(line: 0, reason:"Unknown XML parsing error")
//            }
//        }
//        return delegate.results
//        
//    }
//}

//enum GeneralOutputMakingWorkflow{
//    // MARK: - Agnostic output making
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //                                                 Agnostic output making functions
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    static func makeExportContent(headers: XmlHeaderAttribs, sents: [Sentence], exportFormat: ExportFormat, includeConllSentText: Bool, processingStatus: ProcessingStatus)-> String{
//            var returnString: String = ""
//            switch exportFormat{
//            case .conll, .conllTxt:
//                returnString = sents.generateExportText()
//            case .conllTidy:
//                returnString = sents.generateExportTextTidy()
//            case .xml, .xmlConll:
//                returnString = XMLMakingWorkflow.sentListToXML(headers: headers, sents: sents, exportFormat: exportFormat, includeConllSentText: includeConllSentText, processingStatus: processingStatus)
//            }
//            return returnString
//        }
//    static func makeFilename() -> String {
//        return String(UUID().uuidString.prefix(6))
//    }
//}
//
//enum XMLMakingWorkflow{
//    // MARK: - XML making
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //                                                  XML-making functions :: called in agnostic function
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //1. make safe header attributes
//    //2. Make XML string from list of sentences with output of 1, 2
//    
//    static func makeSafeHeaderAttribs(myConfig: TaggerConfig, pipelineRequest:PipelineBuildRequest ,fileContainerModel: SourceFileContainerModel) -> XmlHeaderAttribs {
//        let xmlSafeXMLAuthor = myConfig.exportConfig.xmlAuthorName.xmlEscaped != "" ? myConfig.exportConfig.xmlAuthorName.xmlEscaped : "author_unknown"
//        let xmlSafeXMLTitle = myConfig.exportConfig.xmlTitle.xmlEscaped != "" ? myConfig.exportConfig.xmlTitle.xmlEscaped : "title"
//        
//        let xmlSafeLang = pipelineRequest.languageCode.displayName.lowercased()
//        let xmlsafeTreebank = pipelineRequest.treebank.short.xmlEscaped
//        let formatter = DateFormatter()
//        formatter.dateFormat = "y-MM-dd HH:mm"
//        formatter.locale = Locale(identifier: "en_US_POSIX")
//        let dateString = formatter.string(from:Date())
//        let xmlsafeDate = dateString.xmlEscaped
//        
//        let xmlsafeSourceFile = fileContainerModel.localSandboxFileURL?.path().xmlEscaped ?? "unk"
//        let runID = UUID().uuidString
//        let xmlsafeExitCondition = myConfig.progressConfig.exitCondition.xmlEscaped
//        let xmlSafeInterruptRequested = String(myConfig.progressConfig.interruptRequested).xmlEscaped
//        let xmlSafeMaxPipelineStep = myConfig.parsingConfig.maxPipelineStep.title.xmlEscaped
//        let xmlSafeRunRetokeniser = String(myConfig.parsingConfig.runRetokeniser).xmlEscaped
//        let xmlSafeTokenizingMethod = myConfig.parsingConfig.tokenizingMethod.rawValue.xmlEscaped
//        let xmlSafeSentencizingMethod = myConfig.parsingConfig.sentencizingMethod.rawValue.xmlEscaped
//        let xmlSafeArchitecture = pipelineRequest.base
//        let outputStruct = XmlHeaderAttribs(
//            xmlTitle: xmlSafeXMLTitle,
//            xmlAuthorName: xmlSafeXMLAuthor,
//            lang: xmlSafeLang,
//            treebank: xmlsafeTreebank,
//            taggingDate: xmlsafeDate,
//            sourceFile: xmlsafeSourceFile,
//            runID: runID,
//            maxPipelineStep: xmlSafeMaxPipelineStep,
//            modelArchitecture: xmlSafeArchitecture,
//            runRetokeniser: xmlSafeRunRetokeniser,
//            tokenizingMethod: xmlSafeTokenizingMethod,
//            sentencizingMethod: xmlSafeSentencizingMethod,
//            maxWords: String(myConfig.parsingConfig.maxWords),
//            maxSeqLen: String(myConfig.parsingConfig.maxSeqLen),
//            exitCondition: xmlSafeInterruptRequested,
//            interruptRequested: xmlsafeExitCondition
//        )
//        return outputStruct
//    }
//    
//    static func sentListToXML(headers: XmlHeaderAttribs, sents: [Sentence], exportFormat: ExportFormat, includeConllSentText: Bool, processingStatus: ProcessingStatus) -> String {
//        let safeHeaderAttribs = headers
//        let sentences = sents
//        let sentCount = String(sentences.count)
//        let tokCount = String(sentences.generateTokCount())
//        var outputStore: [String] = []
//        
//        let xmlHeader = """
//        <?xml version="1.0" encoding="utf-8"?>
//          <TEI.2>
//          <teiHeader>
//            <fileDesc>
//            <titleStmt>
//            <title>\(safeHeaderAttribs.xmlTitle)</title>
//            <author>\(safeHeaderAttribs.xmlAuthorName)</author>
//            </titleStmt>
//            <publicationStmt>
//            <publisher />
//            <date />
//            <pubDate />
//                <sourceDesc 
//                    model="\(safeHeaderAttribs.lang.lowercased())"
//                    treebank="\(safeHeaderAttribs.treebank)"
//                    tagging_date="\(safeHeaderAttribs.taggingDate)"
//                    sourcefile="\(safeHeaderAttribs.sourceFile)"
//                    runID="\(safeHeaderAttribs.runID)"
//                    maxPipelineStep="\(safeHeaderAttribs.maxPipelineStep)"
//                    modelArchitecture="\(safeHeaderAttribs.modelArchitecture)"
//                    runRetokeniser="\(safeHeaderAttribs.runRetokeniser)"
//                    tokenizingMethod="\(safeHeaderAttribs.tokenizingMethod)"
//                    sentencizingMethod="\(safeHeaderAttribs.sentencizingMethod)"
//                    maxWords="\(safeHeaderAttribs.maxWords)"
//                    maxSeqLen="\(safeHeaderAttribs.maxSeqLen)"
//                    sentCount="\(sentCount)"
//                    tokenCount="\(tokCount)"
//                    exitCondition="\(processingStatus.exitStatus)"
//                    interruptRequested="\(processingStatus.interruptRequested)">
//                </sourceDesc>
//            </fileDesc>
//            <profileDesc>
//                <langUsage>
//                <language ident="\(safeHeaderAttribs.lang)"/>
//                </langUsage>
//            <textDesc thema=\"\" type="unk" sub_genre=\"\" />
//            </profileDesc>
//        </teiHeader>
//        <text>
//        <body>
//        <p>        
//        """
//        let xmlFooter = """
//        </p>
//        </body>
//        </text>
//        </TEI.2>
//        """
//        
//        outputStore.append(xmlHeader)
//        for sentence in sentences {
//            let addConllMetas: Bool = true
//            if addConllMetas{
//                outputStore.append(contentsOf: sentence.conllMetas)
//            }
//            outputStore.append(sentence.makeXMLsent(
//                exportFormat: exportFormat,
//                includeConllSentText: includeConllSentText
//            )
//            )
//        }
//        outputStore.append(xmlFooter)
//        let returnItem = outputStore.joined(separator: "\n")
//        //        print("returnItem 937 count = \(returnItem.count)")
//        return returnItem
//        
//    }
//    
//    static func makeSentDictionaryHeader(sentNum: Int, tokNum: Int, safeHeaderAttribs: XmlHeaderAttribs, processingStatus: ProcessingStatus)-> String{
//        
//        let xmlHeader = """
//        <?xml version="1.0" encoding="utf-8"?>
//        <TEI.2>
//        <teiHeader>
//        <fileDesc>
//        <titleStmt>
//        <title>\(safeHeaderAttribs.xmlTitle)</title>
//        <author>\(safeHeaderAttribs.xmlAuthorName)</author>
//        </titleStmt>
//        <publicationStmt>
//        <publisher />
//        <date />
//        <pubDate />
//        <sourceDesc 
//            model="multi"
//            treebank="multi"
//            tagging_date="\(safeHeaderAttribs.taggingDate)"
//            sourcefile="\(safeHeaderAttribs.sourceFile)"
//            runID="\(safeHeaderAttribs.runID)"
//            maxPipelineStep="\(safeHeaderAttribs.maxPipelineStep)"
//            modelArchitecture="multi"
//            runRetokeniser="multi"
//            tokenizingMethod="\(safeHeaderAttribs.tokenizingMethod)"
//            sentencizingMethod="\(safeHeaderAttribs.sentencizingMethod)"
//            maxWords="\(safeHeaderAttribs.maxWords)"
//            maxSeqLen="\(safeHeaderAttribs.maxSeqLen)"
//            sentCount="\(sentNum)"
//            tokenCount="\(tokNum)"
//            exitCondition="\(processingStatus.exitStatus)"
//            interruptRequested="\(processingStatus.interruptRequested)">
//        </sourceDesc>
//        </fileDesc>
//        <profileDesc>
//        <langUsage>
//        <language ident="\(safeHeaderAttribs.lang)"/>
//        </langUsage>
//        <textDesc thema=\"\" type="unk" sub_genre=\"\" />
//        </profileDesc>
//        </teiHeader>
//        <text>
//        <body>
//        <p>        
//        """
//            
//        return xmlHeader
//    }
//}
//
//enum WritingWorkflow{
//    // MARK: - Writing
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //                                                  Writing to file functions
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    // 1. Write stirng to location : as used in main version.
//    // 2. Run write coordinator :: run 3  with diff outputs then 4. No longer used
//    // 3. write string dump :: write string to named files on macOS AND iOS device ; No longer used
//    // 4. writtoFile ; No longer used
//    // write string to location
//    static func saveFileToChosenLocation(
//        myConfig: TaggerConfig,
//        exportContent: String,
//        pipelineRequest: PipelineBuildRequest,
//        runID: String,
//        processingStatus: ProcessingStatus,
//        additional: AdditionalExportParams? = nil
//    ) -> RunMetas{
//        var savedURL: URL?
//        var exportStatusMessage: String
//        //        print("@line1046, maxLenWords == \(myConfig.parsingConfig.maxWords) and max SeqLen == \(myConfig.parsingConfig.maxSeqLen)")
//        var updatedExportFormat: ExportFormat = myConfig.exportConfig.selectedExportFormat
//        var updatedIncludeConllSentText: Bool = myConfig.exportConfig.includeConllSentText
//        // if running an additional export, use these values passed through the optional
//        if let additionalParams = additional{
//            updatedExportFormat = additionalParams.exportFormat
//            updatedIncludeConllSentText = additionalParams.includeConllSentText
//        }
//        
//        guard let folderURL = myConfig.exportConfig.targetFolderURL else {
//            if myConfig.parsingConfig.verbosity.rawValue > 1{ print("Guard 661 fail") }
//            exportStatusMessage = "Guard failure in save file to chosen location"
//            return RunMetas(
//                runID: runID,
//                exportFormat: updatedExportFormat,
//                includeConllSentIdLine: myConfig.exportConfig.includeConllSentIdLine,
//                includeConllSentText: updatedIncludeConllSentText,
//                inputFileType: myConfig.inputConfig.inputFileType,
//                lang: pipelineRequest.languageCode.rawValue,
//                maxPipelineStep: myConfig.parsingConfig.maxPipelineStep,
//                message: exportStatusMessage,
//                outputFileName: myConfig.exportConfig.fileName,
//                processedCount: myConfig.progressConfig.processedCount,
//                runResentenciser: myConfig.parsingConfig.runResentenciser,
//                runRetokeniser: myConfig.parsingConfig.runRetokeniser,
//                safeHeaderAttribs: myConfig.outputData.safeHeaderAttribs,
//                savedURL: savedURL ??  nil,
//                selectedRetokenisationType: myConfig.parsingConfig.selectedRetokenisationType,
//                sentencizingMethod: myConfig.parsingConfig.sentencizingMethod,
//                sourceFileName: myConfig.inputConfig.displayName,
//                sourceFileURL: myConfig.inputConfig.selectedInputFile,
//                targetFolderURL: myConfig.exportConfig.targetFolderURL,
//                tokenizingMethod: myConfig.parsingConfig.tokenizingMethod,
//                totalCount: myConfig.progressConfig.totalCount,
//                treebank: pipelineRequest.treebank.short,
//                processingStatus: processingStatus,
//                unread: true
//            )
//        }
//        if myConfig.parsingConfig.verbosity.rawValue > 1 { print("Guard 661 pass")  }
//        do {
//            print("export content inside Exporter service count == \(exportContent.count)")
//            savedURL = try PipelineServices.ExporterService.exportDataToFile(
//                exportContent: exportContent,
//                customName: "\(myConfig.exportConfig.fileName)_\(pipelineRequest.treebank.short)_\(pipelineRequest.base.keyChunk)_\(pipelineRequest.languageCode.keyChunk)_\(updatedExportFormat.rawValue)",
//                targetFolderURL: folderURL,
//                exportFormat: updatedExportFormat,
//                verbosity: myConfig.parsingConfig.verbosity
//            )
//            exportStatusMessage = "Successfully exported to"
//            if let savedURL {
//                if myConfig.parsingConfig.verbosity.rawValue > 1{
//                    print("Line 685: \(savedURL)")
//                }
//                exportStatusMessage += "\(savedURL.lastPathComponent)"
//                if myConfig.parsingConfig.verbosity.rawValue > 1 {print (exportStatusMessage) }
//            }
//        } catch {
//            exportStatusMessage = "Export failed: \(error.localizedDescription)"
//            if myConfig.parsingConfig.verbosity.rawValue > 1{
//                print("return 690: \(exportStatusMessage)")
//            }
//        }
//        if myConfig.parsingConfig.verbosity.rawValue > 1{
//            print("return 694: ")
//        }
//        
//        return RunMetas(
//            runID: runID,
//            exportFormat: myConfig.exportConfig.selectedExportFormat,
//            includeConllSentIdLine: myConfig.exportConfig.includeConllSentIdLine,
//            includeConllSentText: myConfig.exportConfig.includeConllSentText,
//            inputFileType: myConfig.inputConfig.inputFileType,
//            lang: myConfig.parsingConfig.selectedLanguage.rawValue,
//            maxPipelineStep: myConfig.parsingConfig.maxPipelineStep,
//            message: exportStatusMessage,
//            outputFileName: myConfig.exportConfig.fileName,
//            processedCount: myConfig.progressConfig.processedCount,
//            runResentenciser: myConfig.parsingConfig.runResentenciser,
//            runRetokeniser: myConfig.parsingConfig.runRetokeniser,
//            safeHeaderAttribs: myConfig.outputData.safeHeaderAttribs,
//            savedURL: savedURL,
//            selectedRetokenisationType: myConfig.parsingConfig.selectedRetokenisationType,
//            sentencizingMethod: myConfig.parsingConfig.sentencizingMethod,
//            sourceFileName: myConfig.inputConfig.displayName,
//            sourceFileURL: myConfig.inputConfig.selectedInputFile,
//            targetFolderURL: myConfig.exportConfig.targetFolderURL,
//            tokenizingMethod: myConfig.parsingConfig.tokenizingMethod,
//            totalCount: myConfig.progressConfig.totalCount,
//            treebank: myConfig.parsingConfig.selectedTreebank.short,
//            processingStatus: processingStatus,
//            unread: true,
//        )
//    }
//    
//    static func writeToFile(_ content: String, _ path: String) throws {
//        let url = URL(fileURLWithPath: path)
//        try FileManager.default.createDirectory(
//            at: url.deletingLastPathComponent(),
//            withIntermediateDirectories: true
//        )
//        try content.write(to: url, atomically: true, encoding: .utf8)
//        print("Wrote file to: \(url)")
//    }
//}

//-----------------------------------------------------end of FOundation only ------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------


//protocol SentencizationHelper{
//    // Uses Binding in signatuer
//}
//
//extension SentencizationHelper{
    //MARK: Uses Swiftui:: Binding
//enum SentencizationHelper{
//static func retokenisationEncapsulator(myConfig: TaggerConfig, pipeline: PipelineHelper, taggingInProgress: Binding<Bool>) throws -> [HashableSentence]{
//        
//        var sentencesAsStrings: [String] = []
//        
//        if myConfig.parsingConfig.runResentenciser {
//            sentencesAsStrings = myConfig.inputData.resentencizerOutputStrings
//        } else {
//            for sent in myConfig.inputData.allSentences{
//                sentencesAsStrings.append(sent.detokenised)
//            }
//        }
//        
//        let retokenisedSents = try TaggerConfig.ParsingConfig.TokenisationWorkflow.stringSentsToHashableSents(
//            myConfig: myConfig,
//            sents: sentencesAsStrings,
//            pipeline: pipeline,
//        )
//        
//        guard !retokenisedSents.isEmpty else {
//            taggingInProgress.wrappedValue = false
//            throw PipelineError.IngestionError.retokenisationError
//        }
//        
//        return retokenisedSents
//    }

    
//}

// FOundation + NL + SwiftUI

protocol MarkedupString {
}

extension MarkedupString {    // 5 : markup for UI
    //MARK: Uses Swiftui:: Color __ txt mkupext
    static func markupTokenisationInSent(hashableSent: HashableSentence) -> AttributedString{
        
        var result = AttributedString()
        for (index, word) in hashableSent.tokens.enumerated() {
            result.append(AttributedString(word))
            if index < hashableSent.tokens.count - 1 {
                var separator = AttributedString("/")
                separator.foregroundColor = .red // Make separator red
                separator.font = .system(size: 17, weight: .bold)
                result.append(separator)
            }
        }
        return result
    }
}


//enum PostPipelineWorkflow{
//    //----------------------------------------------------------------------------------------------------------------------------
//    //                                                  encapsulation of run inputs, outputs
//    //----------------------------------------------------------------------------------------------------------------------------
//    //----------------------------------------------------------------------------------------------------------------------------
//    //MARK: settings updaters
//    //MARK: Uses Swiftui:: Bindable
//    static func makeTidyRunOutput(myConfig: TaggerConfig, pipelineRequest: PipelineBuildRequest, model: AppModel ) -> RunOutput {
//        @Bindable var model = model
//        var newRunNumber: Int = model.runNum
//        newRunNumber += 1
//        model.runNum = newRunNumber
//        let runID = myConfig.outputData.safeHeaderAttribs.runID
//        let processingStatus = myConfig.progressConfig.processingStatus
//        let exportContent = TaggerConfig.ExportConfig.GeneralOutputMakingWorkflow.makeExportContent(
//            headers: myConfig.outputData.safeHeaderAttribs,
//            sents: myConfig.outputData.outSents,
//            exportFormat: myConfig.exportConfig.selectedExportFormat,
//            includeConllSentText: myConfig.exportConfig.includeConllSentText,
//            processingStatus: processingStatus
//        )
////        print("export content as made @ 1228 :: count == \(exportContent.count)")
////        print("@lin819, maxLenWords == \(myConfig.parsingConfig.maxWords) and max SeqLen == \(myConfig.parsingConfig.maxSeqLen)")
//        let runData: RunData = RunData(
//            runID: runID,
//            sents: myConfig.outputData.outSents,
//            exportContent: exportContent
//        )
//        
//        let runMetas = TaggerConfig.ExportConfig.WritingWorkflow.saveFileToChosenLocation(
//            myConfig: myConfig,
//            exportContent: exportContent,
//            pipelineRequest: pipelineRequest,
//            runID: runID,
//            processingStatus: processingStatus
//        )
//        
//        let runOutput = RunOutput(
//            num: newRunNumber,
//            runID: runID,
//            runData: runData,
//            runMetas: runMetas
//        )
//        return runOutput
//    }
//    
//    static func postprocessSentence(sentence: HashableSentence, parsedTokens: [Token] )->Sentence{
//        
//        let mySent: Sentence = Sentence(
//            sentID: sentence.id,
//            conllData: parsedTokens,
//            conllMetas:  []
//        )
//        return mySent
//    }
//    
//    static func postprocessErrorSent(sentResult: OnSentResult) -> OutputError {
//        let errorType = sentResult.resultType
//        let sentence = sentResult.sentence
//        var tokCount: Int
//        var subTokCount: Int
//        
//        switch errorType {
//        case .empty:
//            tokCount = 0
//            subTokCount = 0
//        case .tooManyWords:
//            tokCount = sentence.tokens.count
//            subTokCount = -1
//        case .tooManySubtoks, .success:
//            tokCount = sentence.tokens.count
//            subTokCount = sentResult.subtokCount
//        case .otherError:
//            tokCount = sentence.tokens.count > 0 ? sentence.tokens.count : -2
//            subTokCount = sentResult.subtokCount > 0 ? sentResult.subtokCount : -2
//        }
//        
//        return OutputError(
//            sentence: sentence,
//            tokCount: tokCount,
//            subtokCount: subTokCount,
//            errorType: errorType
//        )
//    }
//}


//enum PrintWorkflow{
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
//    static func printJSONError(_ error: Error) {
//        let nsError = error as NSError
//        print("Domain:", nsError.domain)
//        print("Code:", nsError.code)
//        if let debug = nsError.userInfo["NSDebugDescription"] {
//            print("Debug:", debug)
//        }
//        if let path = nsError.userInfo["NSJSONSerializationErrorIndex"] {
//            print("Index:", path)
//        }
//    }
//    
//    //3
//    //MARK: Uses Swiftui:: Binding
//    static func dumpDetailsForRunExplicit(myConfig: TaggerConfig, taggingInProgress:Binding<Bool>) throws  {
//        guard myConfig.outputData.outSents.count > 0 else {
//            taggingInProgress.wrappedValue = false
//            throw PipelineError.ProcessingError.noRunOutput
//        }
//        
//        if myConfig.parsingConfig.verbosity.rawValue > 1 {
//            print("Printing conllRaw")
//            print(myConfig.outputData.outSents.generateXMLsentences())
//                    print(myConfig.outputData.outSents.generateExportText())
//            if let printPath = myConfig.exportConfig.targetFolderURL?.path(){
//                print(printPath)
//            } else {
//                print("Problem with print path from URL 274")
//            }
//            print("output name = \(myConfig.exportConfig.fileName)")
//            print("Main actor done, running function 277")
//        }
//    }
//    //not called
//    static func dumpScalars(_ text: String, maxChars: Int = 50) {
//        // called in runTest() function
//        for scalar in text.unicodeScalars.prefix(maxChars) {
//            print("\(scalar) -> \(scalar.value)")
//        }
//    }
//}

//                                                  end of main functions; experimental moved to function_dev
//----------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------
// MARK: - Other
struct NLReturn:  Identifiable{
    var id = UUID()
    let tokRange: String
    let rawTag: String
}

struct NLParseReturn: Identifiable {
    var id = UUID()
    let tag: String
    let nlReturn: [NLReturn]
}

struct NLParseResults: Identifiable{
    var id = UUID()
    let posReturn: NLParseReturn
    let lemmaReturn: NLParseReturn
    let namedEntities: NLParseReturn
}
func getNLTags(text: String) -> NLParseResults{
    // get POS tags with inbuilt tagset, tagger -> No diff btw SCONJ, CCONJ, no proper noun
    var posTags: [NLReturn] = []
    var lemmas: [NLReturn] = []
    var namedEntities: [NLReturn] = []

    let tagger = NLTagger(tagSchemes: [ .lemma, .lexicalClass, .nameType])
    let options: NLTagger.Options = [ .omitWhitespace]
    tagger.string = text

    tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass, options: options) { tag, tokenRange in
        if let tag = tag {
            posTags.append(NLReturn(tokRange: String(text[tokenRange]), rawTag: tag.rawValue))
//            print("Token: \(String(text[tokenRange])) : tag: \(tag.rawValue)")
        }
        return true // signal to enumerator to keep going with enumeration
    }
    tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lemma, options: options) {tag, tokenRange in
        if let tag = tag {
            lemmas.append(NLReturn(tokRange: String(text[tokenRange]), rawTag: tag.rawValue))
//            print("Lemma: \(String(text[tokenRange])) : tag: \(tag.rawValue)")

        }
        return true
    }
    tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .nameType, options: options) {tag, tokenRange in
        if let tag = tag {
            namedEntities.append(NLReturn(tokRange: String(text[tokenRange]), rawTag: tag.rawValue))
//            print("Named: \(String(text[tokenRange])) : tag: \(tag.rawValue)")
        }
        return true
    }
    let posReturn: NLParseReturn = NLParseReturn(tag: "pos", nlReturn: posTags)
    let lemmaReturn: NLParseReturn = NLParseReturn(tag: "lemma", nlReturn: lemmas)
    let namedEntitiesReturn: NLParseReturn = NLParseReturn(tag: "namedEntities", nlReturn: namedEntities)
    return NLParseResults(posReturn: posReturn, lemmaReturn: lemmaReturn, namedEntities: namedEntitiesReturn)
}

/// no longer called::
//func testInstantiatePipeline(myConfig: TaggerConfig)   -> String {
//    // test instantiation of pipeline class based on params chosen
//    var outputString: String = ""
//
//    Task{
//        do {
//            let _ = try CNNBiLSTMPipeline(myConfig: myConfig)
//            await MainActor.run {
//                outputString = "Success"
//            }
//        } catch {
//            await MainActor.run {
//                outputString = "Fail : \(error.localizedDescription)"
//            }
//        }
//    }
//    return outputString
//}
//5

//    static func runWriteCoordinator(lines: [String], rawLines: [String]) throws {
//        try writeStringDump(lines)
//        try writeStringDump(rawLines)
//
//        let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
//        let outputPath = docsDir.appendingPathComponent("output.conllu").path
//        try writeToFile(rawLines.joined(separator: "\n"), outputPath)
//    }
    
//    static func writeStringDump(_ lines: [String]) throws -> URL {
//        // write 2 versions of output string, with FileManager and to specified dev folder
//        let content = lines.joined(separator: "\n")
//        let fileName = "string_dump_\(Int(Date().timeIntervalSince1970 * 1_000_000_000)).conllu"
//
//        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
//        let fileURL = documentsURL.appendingPathComponent(fileName)
//        let newUrl: URL = URL(fileURLWithPath: "/Volumes/Kappa/Xcode/parses/\(fileName)")
//        try content.write(to: newUrl, atomically: true, encoding: .utf8)
//        try content.write(to: fileURL, atomically: true, encoding: .utf8)
//        print("Saved CoNLL dump to: \(fileURL.path)")
//
//        return fileURL
//    }
//2 not called
//static func printFromConllSents(outsents: [Sentence]) throws -> URL{
//    let mySents: [Sentence] = outsents
//    let fileName = "string_dump_\(Int(Date().timeIntervalSince1970 * 1_000_000_000))_special.conllu"
//    let newUrl: URL = URL(fileURLWithPath: "/Volumes/Kappa/Xcode/parses/\(fileName)")
//    
//    var myLines: [String] = []
//    var atStart: Bool = true
//    for sent in mySents {
//        if atStart {
//            atStart = false
//            let pattern =  #"^\n{2}"#
//            var firstSent = sent.conll
//            print(firstSent.count)
//            if let range = firstSent.range(of: pattern, options: .regularExpression) {
//                firstSent.removeSubrange(range)
//            }
//            myLines.append(firstSent)
//            print("Appended length = \(firstSent.count)")
//        } else {
//            myLines.append(sent.conll)
//        }
//    }
//    for sent in mySents {
//        myLines.append(sent.conllTidy)
//    }
//    
//    let content = myLines.joined(separator: "")
//    try content.write(to: newUrl, atomically: true, encoding: .utf8)
//    print("Saved CoNLL dump to: \(newUrl.path)")
//    return newUrl
//}
//2.
//static func loadTextFromBundledFile(inputFile: String, thisExtension: String) throws -> String{
//    do {
//        let normalizedText: String = try Bundle.main.loadText(inputFile, format: thisExtension)
//        return normalizedText
//    } catch {
//        return PipelineError.LoadingError.fileLoadError.localizedDescription
//    }
//} extension + func notCalled
//extension FileNameInputSectionView{
//    func getFullURL(in folderURL: URL) -> URL {
//        @Bindable var model = model
//        // 1. Fallback to a default name if user left it blank
//        let cleanName = model.myConfig.exportConfig.fileName.trimmingCharacters(in: .whitespacesAndNewlines)
//        let finalName = cleanName.isEmpty ? "Untitled" : cleanName
//        return folderURL
//            .appendingPathComponent(finalName)
//            .appendingPathExtension("json")
//    }
//}
