//
//  BERTlikePipeline Structures.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import Foundation
import CoreML

///enum of helper structs
enum BERTpipeHelperStructs{
    // MARK: - Label vocabularies for BERT derived models :: 4x vocabs with loader
    /// The  vocabularies that turn output indices back into labels, from same training as model
    /// these are not the same as for BiLSTM models
    struct LabelVocabs {
        let upos: Vocab
        let feats: Vocab
        let deprel: Vocab
        let lemmaRule: Vocab
    }
    
    // MARK: - Reading Core ML output arrays for bert-derived models to deal with padding
    /// Reads values out of an MLMultiArray without boxing every element. Honours the array's
    /// strides (Core ML may pad rows) and its element type (the model's outputs are normally
    /// float16; float32 and double are handled too).
    struct LogitReader {
        private let array: MLMultiArray             // keeps the buffer alive
        private let base: UnsafeRawPointer
        private let dataType: MLMultiArrayDataType
        private let strides: [Int]
        private let shape: [Int]
        
        /// - Parameters:
        ///   - rank: expected number of dimensions (3 = [1, rows, width], 4 = [1, channels, rows, columns])
        ///   - rows: how many rows the caller will read (words + 1)
        ///   - labels: the vocabulary size this array's label dimension must match (nil to skip)
        init(_ output: MLFeatureProvider, _ name: String, rank: Int, rows: Int,
             labels: Int? = nil) throws  {
            guard let array = output.featureValue(for: name)?.multiArrayValue else {
                throw PipelineError.GenericError.unexpectedOutput("\(name) is missing")
            }
            
            let shape = array.shape.map { $0.intValue }
            guard shape.count == rank, shape[rank - 2] >= rows else {
                throw PipelineError.GenericError.unexpectedOutput("\(name) has shape \(shape); expected rank \(rank) with at least \(rows) rows")
            }
            if let labels {
                let width = rank == 3 ? shape[2] : shape[1]
                guard width == labels else {
                    throw PipelineError.GenericError.unexpectedOutput("\(name) has \(width) labels but the vocabulary has \(labels); the vocabulary files and the model are from different training runs")
                }
            }
            switch array.dataType {
                case .float16, .float32, .double: break
                default: throw PipelineError.GenericError.unexpectedOutput("\(name) has an unsupported element type")
            }
            self.array = array
            self.base = UnsafeRawPointer(array.dataPointer)
            self.dataType = array.dataType
            self.strides = array.strides.map { $0.intValue }
            self.shape = shape
        }
        
        /// rank 3: value at [0, row, column]
        func value(row: Int, column: Int) -> Float {
            load(strides[1] * row + strides[2] * column)
        }
        
        /// rank 3: index of the largest value in a row (over the last dimension)
        func argmax(row: Int) -> Int {
            var best = 0
            var bestValue = -Float.infinity
            for k in 0..<shape[2] {
                let v = value(row: row, column: k)
                if v > bestValue { bestValue = v; best = k }
            }
            return best
        }
        
        /// rank 4 ([1, channels, rows, columns]): value at [0, channel, row, column]
        func value(channel: Int, row: Int, column: Int) -> Float {
            load(strides[1] * channel + strides[2] * row + strides[3] * column)
        }
        
        private func load(_ offset: Int) -> Float {
            switch dataType {
                case .float32:
                    return base.load(fromByteOffset: offset * 4, as: Float.self)
                case .double:
                    return Float(base.load(fromByteOffset: offset * 8, as: Double.self))
                default:                                    // .float16, checked in init
                    return Self.float(fromHalfBits: base.load(fromByteOffset: offset * 2, as: UInt16.self))
            }
        }
        
        /// IEEEhalf -> Float by bit manipulation, so no Float16 type is needed (not available for Intel simulators)
        private static func float(fromHalfBits h: UInt16) -> Float {
            let sign = UInt32(h >> 15) << 31
            let exponent = UInt32((h >> 10) & 0x1F)
            let mantissa = UInt32(h & 0x3FF)
            switch exponent {
                case 0:
                    let magnitude = Float(mantissa) / 16_777_216        // subnormal (or zero): mantissa * 2^-24
                    return sign == 0 ? magnitude : -magnitude
                case 0x1F:
                    return Float(bitPattern: sign | 0x7F80_0000 | (mantissa << 13))   // infinity / NaN
                default:
                    return Float(bitPattern: sign | ((exponent + 112) << 23) | (mantissa << 13))
            }
        }
    }
}
