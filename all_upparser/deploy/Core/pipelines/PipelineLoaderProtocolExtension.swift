//
//  PipelineLoaders.swift
//  Tagger
//
//  Created by Adam on 10/11/2026.
//
import Foundation
import Combine
import CoreML
import NaturalLanguage

/// Common methods for loading pipelines ::  note this protocol has no properties as conforming types have a variety of custom properties
protocol PipelineLoader { }

extension PipelineLoader{
    // loading
    /// seqLen and maxWords are the second dimension of the two [1, N] inputs.
    func makeMlcNames(languageCode: String, base: ModelArchitecture, treebank: String) -> MLCPackagePath {
        var tokName: String
        var tagParsName: String
        tokName = "\(languageCode)\(base.tokName)\(treebank)"
        tagParsName = "\(languageCode)\(base.tagParsName)\(treebank)"
        return MLCPackagePath(tokenizerName: tokName, packageName: tagParsName)
    }
    
    /// get the max number of tokens == maxWords and max number of sub-tokens = seqLen for a model
    static func limits(of model: MLModel) throws -> (seqLen: Int, maxWords: Int) {
        func length(of input: String) throws -> Int {
            guard let shape = model.modelDescription.inputDescriptionsByName[input]?
                .multiArrayConstraint?.shape, shape.count == 2 else {
                throw PipelineError.ConfigurationError.invalidModelInputs("\(input) isn't a [1, N] array input")
            }
            return shape[1].intValue
        }
        let seqLen = try length(of: "input_ids")
        let maxWords = try length(of: "word_index")
        guard maxWords <= seqLen - 1 else {
            throw PipelineError.ConfigurationError.invalidModelInputs(
                "word_index length \(maxWords) must be at most input_ids length \(seqLen) - 1")
        }
        return (seqLen, maxWords)
    }
    
    /// load UPOS, Feats, DEPREL and lemma-rule vocabs
    static func loadLabelVocabularies(languageCode: String,
                                      treebank: String,
                                      bundle: Bundle = .main,
                                      modelArchitecture: ModelArchitecture,
                                      pipelineBuildRequest: PipelineBuildRequest
    ) throws -> BERTpipeHelperStructs.LabelVocabs {
        
        func vocab(_ label: String,  pipelineBuildRequest: PipelineBuildRequest,) throws -> Vocab {
            let name: String
            switch modelArchitecture {
            case .distilbert:
                name = "\(languageCode)_distilbert_\(label)_vocab_\(treebank)"
            case .camembertav2:
                name = "\(languageCode)_camembertav2_\(label)_vocab_\(treebank)"
            case .camembert:
                name = "\(languageCode)_camembert_\(label)_vocab_\(treebank)"
            case .roberta:
                name = "\(languageCode)_roberta_\(label)_vocab_\(treebank)"
                case .cnnBiLSTM, .rnn:
                    throw PipelineError.ConfigurationError.architectureConflict("type1")
            }
            let url = try getSafeAssetURL(named: name, pipelineBuildRequest: pipelineBuildRequest, assetType: AssetType.json)

            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(VocabData.self, from: data)
            return Vocab(data: decoded)
        }

        return BERTpipeHelperStructs.LabelVocabs(
            upos: try vocab("upos",  pipelineBuildRequest: pipelineBuildRequest),
            feats: try vocab("feats", pipelineBuildRequest: pipelineBuildRequest),
            deprel: try vocab("deprel", pipelineBuildRequest: pipelineBuildRequest),
            lemmaRule: try vocab("lemma_rule", pipelineBuildRequest: pipelineBuildRequest)
        )
    }
    static func getSafeAssetURL(named name: String, pipelineBuildRequest: PipelineBuildRequest, assetType: AssetType) throws -> URL {
        let modelname = pipelineBuildRequest.base.keyChunk
        let specificSubfolder = "\(pipelineBuildRequest.base)_lmlmodelc" // hardcoded for moment, as all jsons bundled
        guard let bundleURL = Bundle.main.url(forResource: name, withExtension: assetType.rawValue) else {
            // 2. Fallback: Try the app's sandbox documents directory
            guard let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                throw PipelineError.LoadingError.packageLoadFailed(name, modelname)
            }
            let sandboxURL = documentsDirectory.appendingPathComponent("models").appendingPathComponent(specificSubfolder).appendingPathComponent(name).appendingPathExtension(assetType.rawValue)
            // Verify the file actually exists in the sandbox before returning
            if FileManager.default.fileExists(atPath: sandboxURL.path) {
                return sandboxURL
            } else {
                print("type 111 error")
                throw PipelineError.LoadingError.packageLoadFailed(name, modelname+"foo")
            }
        }
        return bundleURL
    }

    /// safely load ML compiled model
    static func loadMlpackage(named name: String, pipelineBuildRequest: PipelineBuildRequest) throws -> MLModel{
        print("getting mlpackageg for \(name)")
        let modelname = pipelineBuildRequest.base.keyChunk
        let url = try getSafeAssetURL(named: name, pipelineBuildRequest: pipelineBuildRequest, assetType: AssetType.mlmodelc)
        print(url)
        do {
            switch pipelineBuildRequest.base {
                case .distilbert, .camembert, .camembertav2, .roberta, .rnn:
                let configuration = MLModelConfiguration()
                configuration.computeUnits = .all
                return try MLModel(contentsOf: url, configuration: configuration)
            case .cnnBiLSTM:
                return try MLModel(contentsOf: url)
            }
        } catch {
            throw PipelineError.LoadingError.packageLoadFailed("failed to load file \(name) for model \(modelname) ", modelname)
        }
    }
}



