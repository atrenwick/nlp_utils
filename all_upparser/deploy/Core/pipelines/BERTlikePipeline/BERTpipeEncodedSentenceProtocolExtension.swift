//
//  BERTpipeEncodedSentenceProtocol.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//

import Foundation
import CoreML


/// Properties of all sentences encoded by BERT-like processing pipelines
protocol BERTpipeEncodedSentence {
    var inputIDs: [Int32]      { get } // length seqLen
    var wordIndex: [Int32] { get }
    var wordCount : Int { get }
    var length: Int { get }
    var pieces: [[String]]? { get } // subtokens
    var validSlots: Int { get }
}

/// Array-related methods used by BERT-like processing pipelines
extension BERTpipeEncodedSentence {
    /// MLMultiArrays named like the model's inputs: "input_ids" and "word_index" (Int32).
    func multiArrays() throws -> (inputIDs: MLMultiArray, wordIndex: MLMultiArray) {
        return (try makeArray(inputIDs), try makeArray(wordIndex))
    }
    func makeArray(_ values: [Int32]) throws -> MLMultiArray {
        let array = try MLMultiArray(shape: [1, NSNumber(value: values.count)], dataType: .int32)
        let pointer = array.dataPointer.bindMemory(to: Int32.self, capacity: values.count)
        for (i, v) in values.enumerated() { pointer[i] = v }
        return array
    }
}
