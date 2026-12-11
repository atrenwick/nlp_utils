//
//  RNNPipelineLoader.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import Foundation
import CoreML
import Combine
/// loader for RNN pipeline
final class RNNPipelineLoader: ObservableObject, PipelineLoader{
    @Published var loadingProgress: Double = min(1.0, 0.0)
    @Published var statusMessage: String = "Waiting to load"
    @Published var loadingComplete: Bool = false
    
    //    var tokenizer: MLModel?
    var taggerModel: MLModel?
    var lemmatizerModel: MLModel?
    var modelArchitecture: ModelArchitecture?
    var seqLen: Int = 256
    var maxWords: Int = 999
    let verbosity: Verbosity = Verbosity.level0
    var description: String  {modelArchitecture?.description ?? "No description found"}

    init( ){  }
    
    func convertToRealRNNPipe(
        taggerModel: MLModel,
        taggerMeta: RNNTaggerMeta,
        encoderModel: MLModel,
        stepModel: MLModel,
        lemmaMeta: RNNLemmatizerMeta,
        seqLen: Int,
        maxWords: Int,
        languageCode: String,
        treebank: String,
        verbosity: Verbosity,
        tagRole: RNNTagRole,
        normalizeToNFC: Bool,
        lowercaseLemmaInput: Bool
    ) throws -> RNNPipeline {
        return try RNNPipeline(
            taggerModel: taggerModel,
            taggerMeta: taggerMeta,
            encoderModel: encoderModel,
            stepModel: stepModel,
            lemmaMeta: lemmaMeta,
            tagRole: tagRole,
            normalizeToNFC: normalizeToNFC,
            lowercaseLemmaInput: lowercaseLemmaInput,
            maxWords: maxWords,
            seqLen: 999,
            languageCode: languageCode,
            treebank: treebank,
            verbosity: verbosity
        )
    }
    
    // MARK: Loading from a folder of compiled models
    @concurrent
    func loadRNNpipeline(
        myConfig: TaggerConfig,
        pipelineBuildRequest: PipelineBuildRequest,
        onProgress: @MainActor @Sendable (Int, String) -> Void
    ) async throws -> RNNPipeline {
        let myConfig: TaggerConfig = myConfig
        let languageCode = pipelineBuildRequest.languageCode.rawValue
        let treebank = pipelineBuildRequest.treebank.rawValue

        let verbosity: Verbosity = myConfig.parsingConfig.verbosity
        let tagRole: RNNTagRole = .xpos
        let normalizeToNFC: Bool = true
        let lowercaseLemmaInput: Bool = false
        let config = MLModelConfiguration()
        config.computeUnits = .all
        
        await onProgress(1, "Loading tagger data")
        let tagMeta: RNNTaggerMeta = try await Bundle.main.safelyDecodeJson("\(languageCode)_rnn_vocab_rnn")
        
        await onProgress(2, "Loading lemmatizer data")

        let lemMeta: RNNLemmatizerMeta = try await Bundle.main.safelyDecodeJson("\(languageCode)_rnn_encoder_vocab_nmt")
        
        await onProgress(3, "Loading tagger model")
        let taggerModel = try await RNNPipelineLoader.loadMlpackage(named: "\(languageCode)_rnn_model_rnn", pipelineBuildRequest: pipelineBuildRequest)
        
        await onProgress(4, "Loading lemmatizer encoder")
        let encoderModel = try await RNNPipelineLoader.loadMlpackage(named: "\(languageCode)_rnn_encoder_nmt", pipelineBuildRequest: pipelineBuildRequest)

        await onProgress(5, "Loading lemmatizer decoder")
        let decoderStepModel = try await RNNPipelineLoader.loadMlpackage(named: "\(languageCode)_rnn_decoder_step_nmt", pipelineBuildRequest: pipelineBuildRequest)
        
        return try await convertToRealRNNPipe(
            taggerModel: taggerModel,
            taggerMeta: tagMeta,
            encoderModel: encoderModel,
            stepModel: decoderStepModel,
            lemmaMeta: lemMeta,
            seqLen: 999,
            maxWords: maxWords,
            languageCode: languageCode,
            treebank: treebank,
            verbosity: verbosity,
            tagRole: tagRole,
            normalizeToNFC: normalizeToNFC,
            lowercaseLemmaInput: lowercaseLemmaInput,
        )
    }
}
