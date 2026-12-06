//
//  Bundle-Decodable.swift
//  Tagger
//
//  Created by Adam on 06/09/2026.
//

import Foundation
import libxml2

/// methods to define helper functions to load and/or decode text, json and XML
extension Bundle {

    /// safely open and return the text of a text file
    func loadText(_ file: String, format: String) throws -> String {
        let normalizedText: String
        guard let url = self.url(forResource: file, withExtension: nil) else {
            throw PipelineError.LoadingError.resourceMissing(file)
        }
        guard let data = try? Data(contentsOf: url) else {
            throw PipelineError.LoadingError.fileLoadError
        }
        guard let text = String(data: data, encoding: .utf8) else {
            throw PipelineError.IngestionError.utf8DecodeError
        }
        // BBEdit yields texts with tab = 4 spaces so send to \t here
        if format == "conllu" {
            normalizedText = text.replacingOccurrences(
                of: "  +", with: "\t", options: .regularExpression)
        } else {
            normalizedText = text
        }
        return normalizedText
    }
    
    /// safely open and return decoded contents of a JSON file
    func safelyDecodeJson<T: Codable>(_ file: String) throws -> T {
        guard let url = self.url(forResource: file, withExtension: ".json") else {
            throw PipelineError.LoadingError.resourceMissing("\(file).json")
        }
        guard let data = try? Data(contentsOf: url) else {
            throw PipelineError.LoadingError.fileLoadError
        }
        let decoder = JSONDecoder()
        do {
            let localData = Data(data)
            return try decoder.decode(T.self, from: localData)
        } catch let error {
            TaggerConfig.ProgressConfig.printJSONError(error)
            throw PipelineError.LoadingError.fileLoadError
            }
    }
    /// decode JSON file with decoding-error catching
    func decode<T: Codable>(_ file: String) -> T {
        guard let url = self.url(forResource: file, withExtension: nil) else {
            fatalError("Failed to locate \(file) in the bundle")
        }
        guard let data = try? Data(contentsOf: url) else {
            fatalError("Failed to load \(file)")
        }
        
        let decoder = JSONDecoder()
        let formatter = DateFormatter()
        formatter.dateFormat = "y-MM-dd"
        decoder.dateDecodingStrategy = .formatted(formatter)
        
        do {
            let localData = Data(data)
            return try decoder.decode(T.self, from: localData)
            
        } catch DecodingError.keyNotFound(let key, let context){
            fatalError("Failed to decode \(file) from bundle due to missing key : \(key.stringValue)) - \(context.debugDescription)")
            do {
                let _ = try JSONSerialization.jsonObject(with: data)
            } catch {
                TaggerConfig.ProgressConfig.printJSONError(error)
            }
            
        } catch DecodingError.typeMismatch(_, let context){
            print("📍 Coding path:", context.codingPath)
            print("📄 Debug:", context.debugDescription)
            fatalError("Failed to decode file \(file) due to type mismatch : - \(context.codingPath) :: \(context.debugDescription)")
            do {
                let _ = try JSONSerialization.jsonObject(with: data)
            }
            catch {
                TaggerConfig.ProgressConfig.printJSONError(error)
            }
            
        } catch DecodingError.valueNotFound(let type, let context){
            fatalError("Failed to decode file \(file) due to missing \(type )value : - \(context.debugDescription)")
            do {
                let _ = try JSONSerialization.jsonObject(with: data)
            }
            catch {
                TaggerConfig.ProgressConfig.printJSONError(error)
            }
        } catch DecodingError.dataCorrupted(let context){
            fatalError("Failed to decode file \(file) : the file is not valid JSON:: \(context)")
            do {
                let _ = try JSONSerialization.jsonObject(with: data)
            } catch {
                TaggerConfig.ProgressConfig.printJSONError(error)
            }
        } catch {
            fatalError("Failed to decode \(file) : \(error.localizedDescription)")
        }
    }
    
    /// safely return the contents of an XML document as n xmlDoc pointer
    func decodeXML(_ file: String) -> xmlDocPtr {
        guard let url = self.url(forResource: file, withExtension: nil) else {
            fatalError("Failed to locate \(file) in bundle.")
        }
        guard let doc = xmlReadFile(url.path, nil, 0) else {
            fatalError("Failed to parse \(file) as XML.")
        }
        return doc
    }
}
