//
//  WPieceHelper.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//

import Foundation
import CoreML

protocol WPieceHelper {
    var idToToken: [[UInt8]] { get }        // the stored property both structs already have
    
    var clsID: Int32 { get }
    var sepID: Int32 { get }
    func encodeDetailed(words: [String], collectPieces: Bool) -> (inputIDs: [Int32], wordIndex: [Int32], pieces: [[Int32]])
    func encodeUnpadded(words: [String]) -> (inputIDs: [Int32], wordIndex: [Int32])
    func pieces(for word: String) -> [Int32]
    func strings(for ids: [Int32]) -> [String] // func which uses idToToken
    func subtokens(for word: String) -> [String]
}

extension WPieceHelper {
    func encodeDetailed(words: [String], collectPieces: Bool) -> (inputIDs: [Int32], wordIndex: [Int32], pieces: [[Int32]]) {
        var ids: [Int32] = [clsID]
        var wordIndex: [Int32] = [0]                    // ROOT slot points at [CLS]
        var perWord: [[Int32]] = []
        for word in words {
            wordIndex.append(Int32(ids.count))
            let wordPieces = pieces(for: word)
            ids.append(contentsOf: wordPieces)
            if collectPieces { perWord.append(wordPieces) }
        }
        ids.append(sepID)
        return (ids, wordIndex, perWord)
    }

    func strings(for ids: [Int32]) -> [String] {
        ids.map { String(decoding: idToToken[Int($0)], as: UTF8.self) }
    }

    func subtokens(for word: String) -> [String] { strings(for: pieces(for: word)) }

    func encodeUnpadded(words: [String]) -> (inputIDs: [Int32], wordIndex: [Int32]) {
        let result = encodeDetailed(words: words, collectPieces: false)
        return (result.inputIDs, result.wordIndex)
    }

}
