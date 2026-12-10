//
//  URLExtensions.swift
//  Tagger
//
//  Created by Adam on 10/12/2026.
//

import Foundation

extension URL {
    var normalizedDir: URL {
        standardizedFileURL.resolvingSymlinksInPath()
    }
}
