//
//  Custom Protocols and Extensions and Services that pipelines use
//  Tagger
//
//  Created by Adam on 20/10/2026.
//

import Foundation
import CoreML
import SwiftUI


///MARK: : services for pipelines : static functs on Structs used with results
enum PipelineServices {
    struct ResultStorageManager {
        @discardableResult
        static func getRunsDirectory() throws -> URL? {
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let runsURL = documents.appendingPathComponent("runs", isDirectory: true)
            
            do {  // Automatically creates the folder if it's missing
                try FileManager.default.createDirectory(at: runsURL, withIntermediateDirectories: true, attributes: nil)
                return runsURL
            } catch {
                print("Failed to create 'runs' directory: \(error)")
                throw PipelineError.ExportError.outputFolderCreationError
            }
        }
        // save run data in sandbox
        static func saveRun(_ runOutput: RunOutput) throws ->URL? {
            guard let runsFolder = try getRunsDirectory() else { throw PipelineError.ExportError.outputFolderCreationError }
            let fileURL = runsFolder.appendingPathComponent("\(runOutput.id).json")
            
            do {
                let data = try JSONEncoder().encode(runOutput)
                try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
                print("Successfully saved to: \(fileURL.path)")
                return fileURL
            } catch {
                print("Failed to save result: \(error)")
                throw PipelineError.ExportError.fileSaveError(filename: fileURL.absoluteString)
            }
        }
        
        static func loadRun(runID: String) throws -> RunOutput? {
            guard let runsFolder = try getRunsDirectory() else { throw PipelineError.ExportError.outputFolderCreationError }
            let fileURL = runsFolder.appendingPathComponent("\(runID).json")
            
            do {
                let data = try Data(contentsOf: fileURL)
                return try JSONDecoder().decode(RunOutput.self, from: data)
            } catch {
                print("Failed to load result: \(error)")
                return nil
            }
        }
    }
    struct ExporterService {
         /// 1. A reusable helper function to resolve the bookmark from standard UserDefaults
        static func resolveDefaultBookmark() -> URL {
            let defaults = UserDefaults.standard
            if let data = defaults.data(forKey: "outputDirBookmark") {
                var isStale = false
                if let resolved = try? URL(resolvingBookmarkData: data,
                                         options: .withoutUI,
                                         relativeTo: nil,
                                         bookmarkDataIsStale: &isStale) {
                    return resolved
                }
            }
            // Fallback default if bookmark is missing or fails to resolve
            return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        }
        
        /// Writes processing output string directly to a user-selected folder URL
        static func exportDataToFile(
            exportContent: String,
            customName: String,
            targetFolderURL: URL,
            exportFormat: ExportFormat,
            verbosity: Verbosity
        ) throws -> URL {
            //1 check file extension
            let fileExtension = exportFormat.fileExtension
            if verbosity.rawValue > 1 { print("step1 success : file extension exists") }

            // 2. Format sanitized filename
            var safeName = customName.sanitizedFileName
            if !safeName.hasSuffix(".\(fileExtension)") { safeName += ".\(fileExtension)" }
            if verbosity.rawValue > 1 { print(safeName) ;  print("step2 success") }

            // 3. Resolve directory & obtain security scope
            let (folder, _) = try resolveOutputDir(targetFolderURL: targetFolderURL)

            // 4a. Elevate security permissions BEFORE constructing child paths
            let gotAccess = folder.startAccessingSecurityScopedResource()
            if verbosity.rawValue > 1 {
                 print("step4a gotAccess == \(gotAccess), scheme == \(folder.scheme ?? "nil")") }
            defer {
                if gotAccess {
                    folder.stopAccessingSecurityScopedResource()
                }
            }
            // 4b. Construct destination path inside the accessed directory
            let destinationFileURL = folder.appendingPathComponent(safeName)
            if verbosity.rawValue > 1  && destinationFileURL.isFileURL {
                print("line 653: step4b success:: -> \(destinationFileURL)")
            } else {
                print("destination file URL failed isURL test @ ling 655")
            }
            // 5. Write
            do {
                try exportContent.write(to: destinationFileURL, atomically: true, encoding: .utf8)
                if verbosity.rawValue > 1 {
                    print("step5 success URL == \(destinationFileURL.path())")
                }
            } catch {
                let e = error as NSError
                print("write failed: \(e.domain) \(e.code) \(e.localizedDescription)")
                throw error
            }
            return destinationFileURL
        }

        static func resolveOutputDir(targetFolderURL: URL) throws -> (url: URL, isSecurityScoped: Bool) {
            let defaults = UserDefaults.standard
            if let data = defaults.data(forKey: StoreKey.outputBookmark) {
                var isStale = false
                do {  // Resolve using security scope options
                    let resolvedURL = try URL(
                        resolvingBookmarkData: data,
                        options: .withoutUI,
                        relativeTo: nil,
                        bookmarkDataIsStale: &isStale
                    )
                    
                    if isStale {  // If bookmark is stale, refresh and update stored data
                        if resolvedURL.startAccessingSecurityScopedResource() {
                            defer { resolvedURL.stopAccessingSecurityScopedResource() }
                            if let freshData = try? resolvedURL.bookmarkData(
                                options: .minimalBookmark,
                                includingResourceValuesForKeys: nil,
                                relativeTo: nil
                            ) {
                                defaults.set(freshData, forKey: StoreKey.outputBookmark)
                            }
                        }
                    }
                    return (resolvedURL, true)
                } catch { print("Failed to resolve bookmark: \(error)") }
            }
            
            // Fallback: URL chosen in current session or internal sandbox
            let fallback = targetFolderURL.isFileURL
                ? targetFolderURL
                : URL(fileURLWithPath: targetFolderURL.path, isDirectory: true)
            return (fallback, false)
        }
    }
}


/*
// distilbert wptok methods
encodeDetailed(words: [String], collectPieces: Bool) -> (inputIDs: [Int32], wordIndex: [Int32], pieces: [[Int32]])

 
//cambertav2 methods in tokenizer::
 encodeDetailed(words: [String], collectPieces: Bool) -> (inputIDs: [Int32], wordIndex: [Int32], pieces: [[Int32]])
 
 */
