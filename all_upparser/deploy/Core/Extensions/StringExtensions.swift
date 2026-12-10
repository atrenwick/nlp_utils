//
//  StringExtensions.swift
//  Tagger
//
//  Created by Adam on 10/12/2026.
//

import Foundation

//MARK: string extensions

extension String {
    var isLower: Bool {
        self == self.lowercased() && self != self.uppercased()
    }

    var sanitizedNumberString: String {
        let cleaned = self.filter { $0.isNumber }
        return cleaned.isEmpty ? "0" : cleaned
    }
    
    var sanitizedFileName: String {
        let invalidCharacters = CharacterSet(charactersIn: "/\\?%*|\":<>")
            .union(.newlines)
            .union(.controlCharacters)
        let cleaned = self.components(separatedBy: invalidCharacters).joined(separator: "_")
        let trimmed = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Export_Output" : trimmed
    }

    var xmlEscaped: String {
        var result = self
        result = result.replacingOccurrences(of: "&", with: "&amp;")   // must be first
        result = result.replacingOccurrences(of: "<", with: "&lt;")
        result = result.replacingOccurrences(of: ">", with: "&gt;")
        result = result.replacingOccurrences(of: "\"", with: "&quot;")
        result = result.replacingOccurrences(of: "'", with: "&apos;")
        return result
    }

    var asTempToken: TempToken {
            return TempToken(form: String(self))
        }
}
