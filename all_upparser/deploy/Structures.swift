//
//  Structures.swift
//  Tagger
//
//  Created by Adam on 06/09/2026.
//

import Foundation
import CoreML
import SwiftUI

struct AdditionalExportParams{
    let exportFormat: ExportFormat
    let includeConllSentText: Bool
}

struct ConfigurationRules {
    // Define which languages are available per architecture
    static func availableLanguages(for architecture: ModelArchitecture) -> [Language] {
        switch architecture {
            case .camembert, .camembertav2:
                return [.FR]
            case .rnn:
                return [.EN, .FR, .ENM, .FRM, .FRO]
            case .roberta:
                return [.EN, .FR]
            case .cnnBiLSTM:
                return [.EN, .FR, .ANG, .DE, .FRM, .FRO].sorted {$0.rawValue < $1.rawValue}
            case .distilbert:
                return [.EN, .FR, .ANG, .DE, .FRM, .FRO].sorted {$0.rawValue < $1.rawValue}
                
        }
    }
    
    // Define which treebanks are available based on the language & architecture combination
    static func availableTreebanks(for architecture: ModelArchitecture, language: Language) -> [Language.Treebank] {
        let availableTBs: [Language.Treebank]
        
        switch architecture {
        case .cnnBiLSTM:
            switch language {
                case .EN: return [.enTB1, .enTB2, .enTB3]
                case .FR: return [.frTB1, .frTB2, .frTB3]
                case .DE:  return [.deTB1, .deTB2]
                case .ANG: return [.angTB1]
                case .FRM: return [.frmTB1]
                case .FRO: return [.froTB1]
                case .ENM: return [.enmTB1]
            }
            case .camembertav2:
            switch language {
                case .FR: return [.frTB1]
            default : return []
            }

            case .camembert:
            switch language {
                case .FR: return [.frTB1, .frTB4]
            default : return []
            }
            
            case .roberta:
                switch language{
                    case .FR: return [.frTB1]
                    case .EN: return [.enTB1]
                    default: return []
                }
                
            case .rnn:
                switch language{
                    case .FR: return [.frTB1]
                    case .EN: return [.enTB1]
                    default: return [.frTB1]
                }
                
        case .distilbert:
            switch language {
            case .FR: return [.frTB1, .frTB2, .frTB3]
            case .DE: return [.deTB1]
            case .ANG: return [.angTB1]
            case .EN: return [.enTB1, .enTB2]
            case .FRM: return [.frmTB1]
            case .FRO: return [.froTB1]
            case .ENM: return [.enmTB1]
            }
        }
        
        return availableTBs.sorted { $0.rawValue < $1.rawValue }
    }
}

struct Document {
    var id = UUID()
    let sentences:[Sentence]
    
    var docAsRaw: String{
        var internalList: [String] = []
        for sentence in sentences {
            internalList.append(sentence.conll)
            internalList.append("\n")
        }
        return internalList.joined(separator: "\n")
    }
}

struct HashableSentence: Hashable {
    // sentence as id + list of strings as input for parser
    let id: String
    let tokens: [String]
    let conllMetas: [String]
    var detokenised: String {
        tokens.joined(separator: " ")
    }
    let uuidList: [String]
    
    func markupTokenisationInSent() -> AttributedString{
        
        var result = AttributedString()
        for (index, word) in tokens.enumerated() {
            result.append(AttributedString(word))
            if index < tokens.count - 1 {
                var separator = AttributedString("/")
                separator.foregroundColor = .red // Make separator red
                separator.font = .system(size: 17, weight: .bold)
                result.append(separator)
            }
        }
        return result
    }

}

struct OnSentResult: Identifiable {
    var id = UUID()
    let sentence: HashableSentence // input sent
    var subtokCount: Int = -1
    let resultType: OnSentResultType
    let decoded: [Token]
}

struct OutputError: Identifiable {
    var id = UUID()
    let sentence: HashableSentence
    let tokCount: Int
    let subtokCount: Int
    let errorType: OnSentResultType
}

struct OutputFileListHelper: Identifiable{
    let id: UUID
    let runID: String
    let url: URL
}

struct PipelineBuildRequest: Identifiable{
    var id = UUID()
    let languageCode: Language
    let base: ModelArchitecture
    let treebank: Language.Treebank
    
    var description: String {
        "\(base.displayName) - \(languageCode.rawValue) - \(treebank.short)"
    }
    
    func describePipeline() -> PipelineDesc{
        return PipelineDesc(tb: treebank.shortTidy,
                            lang: languageCode.displayName,
                            tok: base.internalTokeniser,
                            llm: base.llm
                            )
    }
    func makePipeReqKey() -> String {
        [base.keyChunk, languageCode.keyChunk, treebank.keyChunk]
            .joined(separator: "-")
    }
}

struct PipelineDesc{
    let tb: String
    let lang: String
    let tok: String
    let llm: String
    
    func describe() -> String {
        return " \(self.tb) - \(self.lang) - \(self.tok) - \(self.llm)"
    }
}

struct MLCPackagePath {
    let tokenizerName: String
    let packageName: String
}

struct RegexLangPatternToLangMap: Identifiable{
    var id = UUID()
    let string: String
    let langValue: Language
    
    var asRegex: Regex<Substring>{
        try! Regex(string)
    }
}

struct ComparisonElement: Identifiable {
    var id = UUID()
    let uuid: String
    let tokID: String
    let form: String
    
    let pos1: String
    let pos2: String
    
    let lemma1: String
    let lemma2: String
    
    let feats1: String
    let feats2: String
    
    let deprel1: String
    let deprel2: String

    let head1: String
    let head2: String
}

struct Sentence: Identifiable, Codable {
    var id = UUID()
    let sentID: String
    let conllData: [Token]
    let conllMetas: [String]
    var tokCount: Int { conllData.count }
    var sentIdAsMeta: String {  "\n\n# sent_id = \(runSentIdRegexes)"   }

    var runSentIdRegexes: String{
        var content = sentID.trimmingCharacters(in: .newlines)
        // 2. Remove existing header if any
        let pattern = #"^\s*#\s*sent_id\s*=\s*"#
            if let range = content.range(of: pattern, options: .regularExpression) {
                content.removeSubrange(range)
            }
        // 3. Re-trim ONLY newlines from the payload before applying header
        content = content.trimmingCharacters(in: .newlines)
        return content
    }
    
    var conllMetaTextLine: String {
        var internalList: [String] = ["# sent_text = "]
        internalList.append(contentsOf: conllData.map {$0.form})
        return internalList.joined(separator: " ")
    }
    var conll: String {
        var conllString = ["\n# sent_id = \(sentID)"]
        conllString.append(contentsOf: conllData.map {$0.conlluLine} )
        return conllString.joined(separator: "\n")
    }
    
    var conllTidy: String {
        var internalLineList: [String] = []
        for item in formatTidy(){
            internalLineList.append(item)
        }
        return internalLineList.joined(separator: "\n")
    }

    var hashableSentence: HashableSentence{
        //convert to TokenisedSentence for parsing
        var internalTokList: [String] = []
        var internalUUIDList: [String] = []
        for token in conllData{
            internalTokList.append(token.form)
            internalUUIDList.append(token.id.uuidString)
        }
        return HashableSentence(id: sentID, tokens: internalTokList, conllMetas: self.conllMetas, uuidList: internalUUIDList)
    }

    func makeXMLsent(exportFormat: ExportFormat, includeConllSentText: Bool) -> String {
        var xmlTokenElements: [String] = []
        let sentHeader = """
        <s id=\"\(runSentIdRegexes)\">
        """
        let sentFooter = """
            </s>
            """
        xmlTokenElements.append(sentHeader)
        if includeConllSentText {
            xmlTokenElements.append("# sent_id = \(runSentIdRegexes)")
            xmlTokenElements.append(conllMetaTextLine)
        }

        switch exportFormat{
            case .xml:
                xmlTokenElements.append(conllData.makeSentenceXML())
            case .xmlConll:
                xmlTokenElements.append(conllData.makeSentenceXMLconll())
            default:
                return ""
        }
        xmlTokenElements.append(sentFooter)
        return xmlTokenElements.joined(separator: "\n")
    }
    func makeConll(sentInMeta: Bool = true) -> String {
        var lineStore: [String] = []
        lineStore.append(sentIdAsMeta)

        if sentInMeta {
            var sentTextLine = ["# sent = "]
            sentTextLine.append(contentsOf: conllData.map {$0.form} )
            lineStore.append(sentTextLine.joined(separator: " "))
        }
        lineStore.append(contentsOf: conllData.map {$0.conllRaw})
        return lineStore.joined(separator: "\n")
    }
    
    func formatRaw() -> [String]{
        var lines: [ConllLineContent] = conllData.map { .row($0) }
        lines.append(.blank)
        var result = lines.map { line in
            switch line {
            case .row(let tok): return tok.conllRaw
            case .blank: return ""
            }
        }
        result.insert("\n\(sentID)", at: 0)
        return result
    }

    /// Use string count to column-align rows of each sent  independently
    func formatTidy() -> [String] {
        //get lines, add blank for end
        let lines: [ConllLineContent] = conllData.map { .row($0) }
        var result: [String] = []
        result.append(sentIdAsMeta)
        var currentRows: [[String]] = []
        
        func flushSentence() {
            // calculate how to make tidy cols, make tidy cols
            guard let columnCount = currentRows.first?.count else { return }
            var widths = Array(repeating: 0, count: columnCount)
            for row in currentRows {
                for (i, field) in row.enumerated() {
                    widths[i] = max(widths[i], field.count)
                }
            }
            for row in currentRows {
                let padded = row.enumerated().map { i, field in
                    field.padding(toLength: widths[i], withPad: " ", startingAt: 0)
                }
                result.append(padded.joined(separator: "  "))
            }
            currentRows = []
        }

        //process toks, flush, append
        for line in lines {
            switch line {
            case .row(let tok):
                currentRows.append([
                    String(tok.tokid), tok.form, tok.lemma, tok.upos,
                    tok.xpos, tok.feats, tok.head, tok.deprel, tok.col8, tok.col9
                ])
            case .blank:
                flushSentence()
                result.append("")
            }
        }
        flushSentence() // in case the input didn't end with a trailing .blank
        return result
    }
}

struct ProgressBarRateData{
    let eta: String
    let rate: String
}

// struct for manually tokenised, modified inputs, before conversion to Token
struct TempToken: Identifiable, Hashable {
    var id = UUID()
    var form: String
}

struct Token : Identifiable, Codable {
    var id = UUID()
    let tokid: Int
    let form: String
    let lemma: String
    let upos: String
    let xpos: String
    let feats: String
    let head: String
    let deprel: String
    let col8: String
    let col9: String
    let subTokens: [String]?
    let preservedUUID: String?

    // use a single field for POS if only 1 is used, to allow Consolidation
    var pos: String { upos == "_" ? xpos : upos }

    var conlluLine: String {
        [String(tokid), form, lemma, upos, xpos, feats, head, deprel, col8, col9].joined(separator: "\t")
    }
    
    var conllRaw: String{
        [String(tokid), form, lemma, upos, xpos, feats, head, deprel, col8,col9].joined(separator: "\t") //+ "\n"
    } // this includes NL parser outputs for col8,9, but the funct to make the ExportString doesn't call this prop.
    
    var escapedUnwrappedSubtoks: String {
        if let theseItems = subTokens{
            return theseItems.joined(separator: "//").xmlEscaped
        } else {
            return col9.xmlEscaped
        }
    }
    var unwrappedUUID: String {
        preservedUUID ?? "_"
    }
    var asXML: String{
                """
                <w UUID=\"\(unwrappedUUID)\" tokID=\"\(tokid)\"  form=\"\(form.xmlEscaped)\" lemma=\"\(lemma.xmlEscaped)\" upos=\"\(upos.xmlEscaped)\" xpos=\"\(xpos.xmlEscaped)\" feats=\"\(feats.xmlEscaped)\" head=\"\(head.xmlEscaped)\" deprel=\"\(deprel.xmlEscaped)\" secLem=\"\(col8.xmlEscaped)\" subtoks=\"\(escapedUnwrappedSubtoks)\">\(form.xmlEscaped)</w>
                """
    }
}
// MARK: - Vocabulary
///structure to decode the vocab data JSON file -- quelle relationa vec la class data ????
struct VocabData: Decodable {
    let itos: [String]
    let pad: String
    let unk: String
}

/* dealing with XMLconll docs as input */
struct XMLConllElement {
    let id: String  // send_id extracted with xmlparsing
    let blob: String // content of s.text == conll lines with sent id line added in by parser
}
