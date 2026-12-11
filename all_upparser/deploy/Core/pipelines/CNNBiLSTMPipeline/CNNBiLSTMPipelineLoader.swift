//
//  CNNBiLSTMPipelineLoader.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import CoreML
import Foundation
import Combine

/// Lightweight loader for CNNBiLSTM pipeline, not designed to persist or be used for prediction
final class CNNBiLSTMPipelineLoader: ObservableObject, PipelineLoader {
    /// 1. Published properties for UI progress meter to track
    @Published var loadingProgress: Double = min(1.0, 0.0)
    @Published var statusMessage: String = "Waiting to load..."
    @Published var loadingComplete: Bool = false
    
    /// 2. The heavy properties are all optional variables, which will be populated during async loading
    var tokenizerModel: MLModel?
    var taggerModel: MLModel?
    var lemmatizerRunner: LemmatizerRunner?
    var tokenizerCharVocab: Vocab?
    var wordVocab: Vocab?
    var taggerCharVocab: Vocab?
    var uposVocab: Vocab?
    var featsVocab: Vocab?
    var deprelVocab: Vocab?
    var lemmaRuleVocab: Vocab?
    
    /// lightweight properties
    static let rootToken = "<root>"
    static let maxWordLen = 20 // matches tagger_parser/data.py's encode_sentence default
    let maxWords: Int = 256
    let verbosity: Verbosity = Verbosity.level0

    /// 3. LIGHTWEIGHT INIT
    init() {}

    func convertToRealPipeline(
        tokenizerModel: MLModel,
        taggerModel: MLModel,
        lemmatizerRunner: LemmatizerRunner,
        tokenizerCharVocab: Vocab,
        wordVocab: Vocab,
        taggerCharVocab: Vocab,
        uposVocab: Vocab,
        featsVocab: Vocab,
        deprelVocab: Vocab,
        lemmaRuleVocab: Vocab,
        verbosity: Verbosity
    ) throws -> CNNBiLSTMPipeline {
        print("calling converter")
        return CNNBiLSTMPipeline(
            tokenizerModel: tokenizerModel,
            taggerModel: taggerModel,
            lemmatizerRunner: lemmatizerRunner,
            tokenizerCharVocab: tokenizerCharVocab,
            wordVocab: wordVocab,
            taggerCharVocab: taggerCharVocab,
            uposVocab: uposVocab,
            featsVocab: featsVocab,
            deprelVocab: deprelVocab,
            lemmaRuleVocab: lemmaRuleVocab,
            verbosity: verbosity
        )
    }
    /// actually load the pipeline elements with try + await to get optionals then guard to check all optionals have values
    @concurrent
    func loadCNNBiLSTMpipe(
        myConfig: TaggerConfig,
        pipelineBuildRequest: PipelineBuildRequest,
        onProgress: @MainActor @Sendable (Int, String) -> Void
    ) async throws -> CNNBiLSTMPipeline {
//        let languageCode = myConfig.parsingConfig.selectedLanguage.rawValue
//        let treebank = await myConfig.parsingConfig.selectedTreebank.short
        let languageCode = pipelineBuildRequest.languageCode.rawValue
        let treebank = pipelineBuildRequest.treebank.short
        let verbosity = myConfig.parsingConfig.verbosity


        let myConfig: TaggerConfig = myConfig
        let tokenizerModel: MLModel?
        let taggerModel: MLModel?
        let tokenizerCharVocab: Vocab?
        let wordVocab: Vocab?
        let taggerCharVocab: Vocab?
        let uposVocab: Vocab?
        let featsVocab: Vocab?
        let deprelVocab: Vocab?
        let lemmaRuleVocab: Vocab?
        let lemmatizerRunner: LemmatizerRunner?

        // 1. Tokenizer Model
        await onProgress(1, "Loading tokenizer model")
        let tokName = "\(languageCode)_tokenizer_\(treebank)"
        tokenizerModel = try await safeLoad(name: "\(tokName).mlc") {
            try await Self.loadMlpackage(named: tokName, pipelineBuildRequest: pipelineBuildRequest)
        }
        print("tok loaded462")
        // 2. Tagger Model
        await onProgress(2, "Loading tagger")
        let tagName = "\(languageCode)_tagger_parser_\(treebank)"
        taggerModel = try await safeLoad(name: "\(tagName).mlc") {
            try await Self.loadMlpackage(named: tagName, pipelineBuildRequest: pipelineBuildRequest)
        }
        print("tagger loaded469")
        // 3-9. Vocabularies with safeLoad for each to ensure we know WHICH vocab failed
        await onProgress(3, "Loading tokenizer char vocab")
        tokenizerCharVocab = try await safeLoad(name: "\(languageCode)_tokenizer_char_vocab_\(treebank)") {
            try await Vocab.load(named: "\(languageCode)_tokenizer_char_vocab_\(treebank)")
        }

        await onProgress(4, "Loading word vocab")
        wordVocab = try await safeLoad(name: "\(languageCode)_word_vocab_\(treebank)") {
            try await Vocab.load(named: "\(languageCode)_word_vocab_\(treebank)")
        }

        await onProgress(5, "Loading tagger char vocab")
        taggerCharVocab = try await safeLoad(name: "\(languageCode)_tagger_char_vocab_\(treebank)") {
            try await Vocab.load(named: "\(languageCode)_tagger_char_vocab_\(treebank)")
        }

        await onProgress(6, "Loading upos vocab")
        uposVocab = try await safeLoad(name: "\(languageCode)_upos_vocab_\(treebank)") {
            try await Vocab.load(named: "\(languageCode)_upos_vocab_\(treebank)")
        }

        await onProgress(7, "Loading feats vocab")
        featsVocab = try await safeLoad(name: "\(languageCode)_feats_vocab_\(treebank)") {
            try await Vocab.load(named: "\(languageCode)_feats_vocab_\(treebank)")
        }

        await onProgress(8, "Loading deprel vocab")
        deprelVocab = try await safeLoad(name: "\(languageCode)_deprel_vocab_\(treebank)") {
            try await Vocab.load(named: "\(languageCode)_deprel_vocab_\(treebank)")
        }

        await onProgress(9, "Loading lemma rule vocab")
        lemmaRuleVocab = try await safeLoad(name: "\(languageCode)_lemma_rule_vocab_\(treebank)") {
            try await Vocab.load(named: "\(languageCode)_lemma_rule_vocab_\(treebank)")
        }

        // 10. Lemmatizer runner
        await onProgress(10, "Loading neural lemmatizer")
        lemmatizerRunner = try await LemmatizerRunner(languageCode: languageCode, treebank: treebank)

        // guard to check all values actually exist and pass them to the converter, which only takes non-optionals
        guard let tokenizerModel = tokenizerModel, let taggerModel = taggerModel,
              let lemmatizerRunner = lemmatizerRunner, let tokenizerCharVocab = tokenizerCharVocab,
              let wordVocab = wordVocab, let taggerCharVocab = taggerCharVocab,
              let uposVocab = uposVocab, let featsVocab = featsVocab,
              let deprelVocab = deprelVocab, let lemmaRuleVocab = lemmaRuleVocab else {
            await onProgress(0, "Error")
            print("cnnbi-error 121")
            throw PipelineError.ConfigurationError.notReadyToSendToRunner
        }

        return try await convertToRealPipeline(
            tokenizerModel: tokenizerModel,
            taggerModel: taggerModel,
            lemmatizerRunner: lemmatizerRunner,
            tokenizerCharVocab: tokenizerCharVocab,
            wordVocab: wordVocab,
            taggerCharVocab: taggerCharVocab,
            uposVocab: uposVocab,
            featsVocab: featsVocab,
            deprelVocab: deprelVocab,
            lemmaRuleVocab: lemmaRuleVocab,
            verbosity: verbosity
        )
    }
    /// Helper to wrap loading calls. If system error is thrown, it gets caught and custom .missingResource error instead.
    private func safeLoad<T>(
        name: String,
        loader: () async throws -> T
    ) async throws -> T {
        do {
            return try await loader()
        } catch let loadingError as PipelineError.LoadingError {
            // If it's already our custom error, just re-throw it
            throw loadingError
        } catch {
            // It's a system error (File Not Found, etc.), wrap it in our specific error
            throw PipelineError.GenericError.missingResource(name)
        }
    }
}
