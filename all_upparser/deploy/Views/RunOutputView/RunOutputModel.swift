//
//  RunMetas.swift
//  Tagger
//
//  Created by Adam on 29/11/2026.
//
import SwiftUI
import CoreML

struct ConsolidatedAnnotationData: Identifiable, Codable{
    var id = UUID()
    let source: String
    let value: String

    var asXMLPart: String{
        return """
            \(source.xmlEscaped)=\"\(value.xmlEscaped)\"
            """
    }
}

struct ConsolidatedToken: Identifiable, Codable{
    var id = UUID()
    let tokid: Int
    let tokUUID: String
    let form: String
    var posData: [ConsolidatedAnnotationData]
    var lemmaData: [ConsolidatedAnnotationData]
    var featsData: [ConsolidatedAnnotationData]
    var headData: [ConsolidatedAnnotationData]
    var deprelData: [ConsolidatedAnnotationData]
    
    var asXML: String{
        return """
            <w UUID=\"\(tokUUID)\" consoltokID=\"\(id)\" tokID=\"\(tokid)\" form=\"\(form.xmlEscaped)\" \(posData.makeXMLchunk()) \(lemmaData.makeXMLchunk()) \(featsData.makeXMLchunk()) \(headData.makeXMLchunk()) \(deprelData.makeXMLchunk())>\(form.xmlEscaped)</w>  
            """
    }
    enum DataTargets: String, Identifiable, CaseIterable {
        var id: Self { self }
        case posData = "pos"
        case lemmaData =  "lemma"
        case featsData = "feats"
        case headData = "head"
        case deprelData = "deprel"
    }
    
    mutating func appendAnnotations(conllDataToken: Token, runDesc: String, annotation: AnnotationsToCondolidate){
        
        let newItem: ConsolidatedAnnotationData = ConsolidatedAnnotationData(source: "\(runDesc)_\(annotation.nameForXML)", value: conllDataToken[keyPath: annotation.tokenValue])
        // get the actual list of
        self[keyPath: annotation.dataTarget].append(newItem)
        
    }
}

struct ConsolidatedSentence: Identifiable, Codable{
    var id = UUID()
    let sentID: String
    let consolidatedData: [ConsolidatedToken]

    func makeXMLsent() -> String {
        var xmlTokenElements: [String] = []
        let sentHeader = """
        <s id=\"\(sentID)\">
        """
        let sentFooter = """
            </s>
            """
        xmlTokenElements.append(sentHeader)
        xmlTokenElements.append(consolidatedData.makeSentXML())
        xmlTokenElements.append(sentFooter)
        return xmlTokenElements.joined(separator: "\n")
    }
}


struct RunMetas: Identifiable, Codable {
    let id = UUID()
    let runID: String
    let exportFormat: ExportFormat
    let includeConllSentIdLine: Bool
    let includeConllSentText: Bool
    let inputFileType: InputFileType
    let lang: String
    let maxPipelineStep: PipelineStep
    let message: String
    let outputFileName: String
    let processedCount: Int
    let runResentenciser: Bool
    let runRetokeniser: Bool
    let safeHeaderAttribs: XmlHeaderAttribs
    let savedURL: URL?
    let selectedRetokenisationType: RetokenisationType
    let sentencizingMethod: SentencizingMethod
    let sourceFileName: String
    let sourceFileURL: URL?
    let targetFolderURL: URL?
    let tokenizingMethod: TokenizingMethod
    let totalCount: Int
    let treebank : String
    let processingStatus: ProcessingStatus
    var unread: Bool = true
    
    func save() {
        if let encoded = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(encoded, forKey: "SavedData")
        }
    }
}

struct RunOutput: Identifiable, Codable {
    var id = UUID()
    let num: Int
    let runID: String
    let runData: RunData
    var runMetas: RunMetas
    
    var asShortUUID: String {
        String(Array(id.uuidString).suffix(7))
    }
}

struct RunData: Identifiable, Codable {
    var id = UUID()
    let runID: String
    let sents: [Sentence]
    let exportContent: String
    var tokCount: Int {
        // reduce collection to single element : start at 0, add iteratively over elements
        sents.reduce(0) { $0 + $1.conllData.count }
    }
}

struct RunFileWrapper: Decodable {
    let id: UUID
    let runMetas: RunMetas
}


struct RunSelectorHelper{
    let runMetas: RunMetas
    let jsonFile: URL
    
    func descTexts() -> [String] {
        let line1 = String("\(runMetas.sourceFileName) -> \(runMetas.exportFormat.rawValue)")
        let line2 = "\(runMetas.processedCount) sents :: \(runMetas.lang) :: \(runMetas.treebank) :: Steps 2- \(runMetas.maxPipelineStep.rawValue)"
        return [line1, line2]
    }
}

/// Holder for the encoded output of the tagger
struct TaggerRawOutput {
    /// Holds the raw tensors from 1 tagger_parser model call for 1 sent
    ///`seqLen` includes the synthetic ROOT index 0, so real words are indices 1,2....<seqLen.
    let sentence: HashableSentence
    let seqLen: Int
    let uposLogits: MLMultiArray
    let xposLogits: MLMultiArray
    let featsLogits: MLMultiArray
    let ruleLemmaLogits: MLMultiArray //rulebase lemma logits
    let decodedLemmas: [String]
    let arcLogits: MLMultiArray
    let labelLogits: MLMultiArray
}
