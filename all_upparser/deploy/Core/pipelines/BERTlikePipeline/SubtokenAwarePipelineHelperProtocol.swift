//
//  specific.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import Foundation

/// protocol specific to bert-likes for subtoken awareness
protocol SubtokenAwarePipelineHelper {
    var seqLen: Int { get }
}
