//
//  SandboxImporter.swift
//  Tagger
//
//  Created by Adam on 29/11/2026.
//
//import SwiftUI

/// import file from outside to sandbox -> sandbox, via copy, removing old instance
//struct SandboxImporter {
//    static func importToSandbox(from externalURL: URL) throws -> URL {
//        let fileManager = FileManager.default
//        let docsDir = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
//        let targetURL = docsDir.appendingPathComponent(externalURL.lastPathComponent)
//        
//        // Remove old instance if it exists at target path
//        if fileManager.fileExists(atPath: targetURL.path) {
//            try fileManager.removeItem(at: targetURL)
//        }
//        // Copy the file to sandbox
//        try fileManager.copyItem(at: externalURL, to: targetURL)
//        return targetURL
//    }
//}
