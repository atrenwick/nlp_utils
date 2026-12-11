//
//  BERTlikeTokenizerHelper.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import Foundation


protocol BERTlikeTokenizerHelper {
    var showPieces: Bool  { get set }
    func encode(words: [String], seqLen: Int, maxWords: Int) throws -> BERTpipeEncodedSentence?
}

