//
//  used.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//
import Foundation

//MARK: 2 : Classes: for loading, decoding, parsing
///define the vocab class used for input vocabs from ML models used in BERT-like pipes, CNN-BiLSTM
final class Vocab {
    let itos: [String]
    let stoi: [String: Int]
    let pad: String
    let unk: String
    
    //   //init method for the vocab class
    init(data: VocabData) {
        itos = data.itos
        pad = data.pad
        unk = data.unk
        var map = [String: Int](minimumCapacity: data.itos.count)
        for (i, s) in data.itos.enumerated() { map[s] = i }
        stoi = map
    }

    var unkId: Int { stoi[unk] ?? 1 }
    func encode(_ token: String) -> Int {  stoi[token] ?? unkId  }
    func decode(_ id: Int) -> String { (id >= 0 && id < itos.count) ? itos[id] : unk }

    //func to get path to file, load, decode and return decoded data based on name of json file
    static func load(named name: String, bundle: Bundle = .main) throws -> Vocab {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw PipelineError.GenericError.missingResource("\(name).json")
        }
        let data = try Data(contentsOf: url)
        let decoded = try JSONDecoder().decode(VocabData.self, from: data)
        return Vocab(data: decoded)
    }
}
