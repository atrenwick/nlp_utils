//
//  BERTderivedPipelineHelperProtocolExtension.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//


import Foundation
import CoreML

protocol BERTderivedPipelineHelper: LinguisticProcessingHelper, PipelineHelper {
    // things conforming to this protocol will have these
    var labels: BERTpipeHelperStructs.LabelVocabs { get }
    var tokenizer: BERTlikeTokenizerHelper { get }
}

/// extension defining functs available in conforming types
extension BERTderivedPipelineHelper  {

    func tokenize(_ naughtyString: String) -> HashableSentence{
        let input = naughtyString
        let intermediate = input.split(separator: " ")
        let output = intermediate.map {String($0)}
        let outputSent = HashableSentence(id: "e2", tokens: output, conllMetas: [], uuidList: [])
        print("this should't have been callable…")
        return outputSent
    }
    
    func runOnSentence(_ sentence: HashableSentence, myConfig: TaggerConfig, pipelineRequest: PipelineBuildRequest) throws -> OnSentResult {
        if verbosity.rawValue > 0 { print("running on sents with bert pipeline") }
        
        guard !sentence.tokens.isEmpty else {
            return OnSentResult(sentence: sentence, resultType: .empty, decoded: [])
        }
        // maxWords counts the ROOT slot, so the most real words allowed is maxWords - 1
        guard sentence.tokens.count < maxWords else {
            return OnSentResult(sentence: sentence, resultType: .tooManyWords, decoded: [])
        }
        var thisTokenizer: BERTlikeTokenizerHelper
        var currentPieceCount: Int = -3
        /// get the right tokenizer
        switch pipelineRequest.base{
            case .camembert, .roberta:
                if let useThis = tokenizer as? SentencePieceTokenizer {
                    thisTokenizer = useThis
                    thisTokenizer.showPieces = myConfig.exportConfig.getsubtokens
                } else {
                    throw PipelineError.GenericError.unexpectedOutput("tok distilbertA")
                }
            case .camembertav2:
                if let useThis = tokenizer as? CamemBERTv2Tokenizer {
                    thisTokenizer = useThis
                    thisTokenizer.showPieces = myConfig.exportConfig.getsubtokens
                } else {
                    throw PipelineError.GenericError.unexpectedOutput("expected CamV2WPiecetokenizer, found SPtokenizer")
                }
            case .distilbert:
                if let useThis = tokenizer as? WordPieceTokenizer {
                    thisTokenizer = useThis
                    thisTokenizer.showPieces = myConfig.exportConfig.getsubtokens
                } else {
                    throw PipelineError.GenericError.unexpectedOutput("expected WPtokenizer, found SPtokenizer")
                }
            default:
                throw PipelineError.ConfigurationError.architectureConflict("line 445")
        }
        /// use the tokeniser
        do {
            guard let encoded = try? thisTokenizer.encode(words: sentence.tokens, seqLen: seqLen, maxWords: maxWords
            ) else {
                return OnSentResult(sentence: sentence, resultType: .otherError, decoded: [])
            }
            switch pipelineRequest.base {
                case .camembert, .roberta:
                    currentPieceCount = encoded.validSlots
                case .distilbert, .camembertav2:
                    currentPieceCount = encoded.pieces?.count ?? -4
                default:
                    print("parsingConfigArch::\(myConfig.parsingConfig.modelArchitecture) :: cf pipelineReq Base = \(pipelineRequest.base)") 
                    throw PipelineError.ConfigurationError.architectureConflict("line 459")
            }
            let output = try predict(encoded)
            let decoded = try decode(output, words: sentence.tokens, pieces: encoded.pieces, uuidList: sentence.uuidList)
            
            return OnSentResult(sentence: sentence,  subtokCount: currentPieceCount, resultType: .success, decoded: decoded)
            
        } catch PipelineError.TokPieceError.tooManySubwords {
            return OnSentResult(sentence: sentence,  subtokCount: currentPieceCount, resultType: .tooManySubtoks, decoded: [])
        } catch PipelineError.TokPieceError.tooManyWords {                              // backstop; the guard above catches this first
            return OnSentResult(sentence: sentence, resultType: .tooManyWords, decoded: [])
        } catch {
            if verbosity.rawValue > 1 { print("sentence failed: \(error.localizedDescription)") }
            return OnSentResult(sentence: sentence, resultType: .otherError, decoded: [])
        }
    }
    
    func predict(_ encoded: BERTpipeEncodedSentence) throws -> MLFeatureProvider {
        let arrays = try encoded.multiArrays()
        let inputs = try MLDictionaryFeatureProvider(dictionary: [
            "input_ids": MLFeatureValue(multiArray: arrays.inputIDs),
            "word_index": MLFeatureValue(multiArray: arrays.wordIndex),
        ])
        do {
            return try taggerModel.prediction(from: inputs)
        } catch {
            throw PipelineError.ProcessingError.predictionFailed(error)
        }
    }
    /// to enable alignment on input tokenisation, use uuidList
    func decode(_ output: MLFeatureProvider, words: [String], pieces: [[String]]?, uuidList: [String]) throws -> [Token] {
        /// 6 padded output tensors -> labelled tokens. Only the first (words + 1) cols mean anything, rest is PAD
        let n = words.count + 1
        let upos = try BERTpipeHelperStructs.LogitReader(output, "upos_logits", rank: 3, rows: n, labels: labels.upos.itos.count)
        let feats = try BERTpipeHelperStructs.LogitReader(output, "feats_logits", rank: 3, rows: n, labels: labels.feats.itos.count)
        let lemmaRules = try BERTpipeHelperStructs.LogitReader(output, "lemma_rule_logits", rank: 3, rows: n, labels: labels.lemmaRule.itos.count)
        let arc = try BERTpipeHelperStructs.LogitReader(output, "arc_logits", rank: 3, rows: n)
        let deprels = try BERTpipeHelperStructs.LogitReader(output, "label_logits", rank: 4, rows: n, labels: labels.deprel.itos.count)
        
        // deprel, head decoding
        let parse = decodeParse(
            verbosity: verbosity,
            wordCount: words.count,
            deprelVocab: labels.deprel,
            arcScore: { dependent, head in Double(arc.value(row: dependent, column: head)) },
            labelScore: { label, dependent, head in
                Double(deprels.value(channel: label, row: dependent, column: head))
            }
        )
        
        guard parse.count == words.count else {
            throw PipelineError.GenericError.unexpectedOutput(
                "parse decoder returned \(parse.count) (head, deprel) pairs for \(words.count) words")
        }
        var tokens: [Token] = []
        tokens.reserveCapacity(words.count)
        for i in 1..<n {
            let form = words[i - 1]
            let rule = labels.lemmaRule.decode(lemmaRules.argmax(row: i))
            tokens.append(Token(
                tokid: i,
                form: "\(form)",
                lemma: applyLemmaRule(form: form, rule: rule),
                upos: labels.upos.decode(upos.argmax(row: i)),
                xpos: "_",
                feats: labels.feats.decode(feats.argmax(row: i)),
                head: String(parse[i - 1].head),
                deprel: parse[i - 1].deprel,
                col8: "_",
                col9: "_",
                subTokens: pieces?[i - 1],
                preservedUUID: uuidList.count > 1 ? uuidList[i-1] : "_"
            ))
            if verbosity.rawValue > 1{
                var subels: String = "empty"
                let tidy1 = pieces?[i-1]
                if let success = tidy1{
                    subels = success.joined(separator: "/")
                }
                print("\(form) :: \(subels)")
            }
        }
        return tokens
    }
}
