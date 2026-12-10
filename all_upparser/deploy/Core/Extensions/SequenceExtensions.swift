//
//  SequenceExtensions.swift
//  Tagger
//
//  Created by Adam on 10/12/2026.
//
import Foundation

//MARK: sequence  extensions

extension Sequence where Element == ConsolidatedAnnotationData{
    func makeXMLchunk() -> String{
        return self.map {$0.asXMLPart}.joined(separator: " ")
    }
}

extension Sequence where Element == ConsolidatedToken{
    func makeSentXML() -> String{
        return self.map {$0.asXML}.joined(separator: "\n")
    }
}

extension Sequence where Element == Sentence {
    /// Combines calculated properties across all structures
    func generateExportText() -> String {
        return self.map { $0.conll}.joined(separator: "\n")
    }
    func generateExportTextTidy() -> String {
        return self.map { $0.conllTidy }.joined(separator: "\n")
    }
    func generateTokCount() -> String {
        String(self.reduce(0) {$0 + $1.tokCount})
    }
    func generateXMLsentences() -> String{
        return self.map { $0.makeXMLsent(exportFormat: .xml, includeConllSentText: false)} .joined(separator: "\n")
    }
}

extension Sequence where Element == Token {
    /// Combines calculated properties across all structures
    func makeSentenceXML() -> String {
        return self.map { $0.asXML }.joined(separator: "\n")
    }
    func makeSentenceXMLconll() -> String {
        return self.map { $0.conllRaw }.joined(separator: "\n")
    }
}

