//
//  to.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import Foundation
import CoreML

/// protocol to list specifc attribs all pipelines share : no extensions
protocol PipelineHelper {
    var description: String { get }
    var maxWords: Int { get }
    var taggerModel: MLModel { get }
    var verbosity: Verbosity { get }
    var seqLen: Int { get  }
    
}

