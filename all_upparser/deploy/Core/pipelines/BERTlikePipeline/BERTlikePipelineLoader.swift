//
//  BERTlikePipelineLoader.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import CoreML
import Foundation
import Combine

// loader and pipeline based on pipeline using subTokenisers :: loader uses switch on BertBase
class BERTlikePipelineLoader: ObservableObject, PipelineLoader{
    @Published var loadingProgress: Double = min(1.0, 0.0)
    @Published var statusMessage: String = "Waiting to load..."
    @Published var loadingComplete: Bool = false

    var tokenizer: BERTlikeTokenizerHelper?
    var taggerModel: MLModel?
    var labels: BERTpipeHelperStructs.LabelVocabs?
    var modelArchitecture: ModelArchitecture?
    var seqLen: Int = 512
    var maxWords: Int = 192
    let verbosity: Verbosity = Verbosity.level0
    var description: String  {modelArchitecture?.description ?? "No description found"}
    
    // super lightweight init
    init( ){ }
    
    func convertToRealPipeline(
        tokenizer: BERTlikeTokenizerHelper,
        taggerModel: MLModel,
        labels: BERTpipeHelperStructs.LabelVocabs,
        seqLen: Int,
        maxWords: Int,
        languageCode: String,
        treebank: String,
        verbosity: Verbosity
    ) throws -> BERTlikePipeline{
        print("calling converter")
        return BERTlikePipeline(
            taggerModel: taggerModel,
            tokenizer: tokenizer,
            labels: labels,
            seqLen: seqLen,
            maxWords: maxWords,
            verbosity: verbosity
        )
    }
    
    @concurrent
    func loadBERTlikePipeline(
        myConfig: TaggerConfig,
        pipelineBuildRequest: PipelineBuildRequest,
        onProgress: @MainActor @Sendable (Int, String) -> Void
    ) async throws -> BERTlikePipeline{
        let myConfig: TaggerConfig = myConfig
        let languageCode = pipelineBuildRequest.languageCode.rawValue
        let treebank = await pipelineBuildRequest.treebank.short
        let verbosity: Verbosity = myConfig.parsingConfig.verbosity
        print("loading on main thread::", Thread.isMainThread)
        let tokenizer: BERTlikeTokenizerHelper?
        let labels: BERTpipeHelperStructs.LabelVocabs?
        var seqLen: Int?
        var maxWords: Int?
        let modelArchitecture: ModelArchitecture = pipelineBuildRequest.base

        var mlcPackagePaths: MLCPackagePath
        mlcPackagePaths = await makeMlcNames(languageCode: languageCode, base: modelArchitecture, treebank: treebank)
        await onProgress(1, "Loading vocabs")
        labels = try await BERTlikePipelineLoader.loadLabelVocabularies(languageCode: languageCode, treebank: treebank, modelArchitecture: modelArchitecture, pipelineBuildRequest: pipelineBuildRequest)

        switch modelArchitecture {
            case .camembert, .roberta:
                await onProgress(2, "Loading tokenizer")
                print("camembertpipe line 94")
                guard let url = Bundle.main.url(forResource: mlcPackagePaths.tokenizerName, withExtension: "json") else {
                    print("camembertpipe line 96")
                    throw PipelineError.GenericError.missingResource("\(mlcPackagePaths.tokenizerName).json")
                }
                // Wrap in try? to catch file system errors and convert to custom error
                guard let internalTokenizer = try? await SentencePieceTokenizer(tokenizerJSON: url) else {
                    print("camembertpipeline line 101")
                    throw PipelineError.GenericError.missingResource("\(mlcPackagePaths.tokenizerName).json")
                }
                tokenizer = internalTokenizer
            case .camembertav2:
                await onProgress(2, "Loading camembertav2 tokenizer")
                print("Loading camembertav2 tokenizer")

                guard let internalTokenizer = try? await CamemBERTv2Tokenizer.fromBundle(languageCode: languageCode, treebank: treebank) else {
                    print("camembertpipeline line 110")
                    throw PipelineError.GenericError.missingResource("camembertav2 tokenizer files missing.")
                }
                tokenizer = internalTokenizer

            case .distilbert:
                await onProgress(2, "Loading wordpiece tokenizer")
                guard let internalTokenizer = try? await WordPieceTokenizer.fromBundle(languageCode: languageCode, treebank: treebank) else {
                    print("camembertpipeline line 110")
                    throw PipelineError.GenericError.missingResource("WordPiece tokenizer files missing.")
                }
                tokenizer = internalTokenizer
            default:
                throw PipelineError.ConfigurationError.architectureConflict("line365")
        }

        await onProgress(3, "Loading bertlike model")
        let taggerModel = try await BERTlikePipeline.loadMlpackage(named: mlcPackagePaths.packageName, pipelineBuildRequest: pipelineBuildRequest)

        await onProgress(4, "Verifying settings")
            let limits = try await Self.limits(of: taggerModel)
            seqLen = limits.seqLen
            maxWords = limits.maxWords
        
        guard
            let tokenizer = tokenizer, let labels = labels, let seqLen = seqLen, let maxWords = maxWords else {
            await onProgress(0, "Error")
            print("bert-error 117")
            throw PipelineError.ConfigurationError.notReadyToSendToRunner
        }
        return try await convertToRealPipeline(
            tokenizer: tokenizer,
            taggerModel: taggerModel,
            labels: labels,
            seqLen: seqLen,
            maxWords: maxWords,
            languageCode: languageCode,
            treebank: treebank,
            verbosity: verbosity
        )
    }
}
