//
//  SubwordEncoder.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//

import Foundation

/// SentencePieceTokenizer, so the export/prediction code doesn't care which one it has.
protocol SubwordEncoder {
    func encode(words: [String], seqLen: Int, maxWords: Int) throws -> BERTpipeEncodedSentence?
}
