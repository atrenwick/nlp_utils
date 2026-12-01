//
//  RunErrorHelper.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI


protocol RunErrorHelper{
    var myConfig: TaggerConfig { get }
    var toksIn: Int { get }
    
}
extension RunErrorHelper  {
    var errorCases: [OutputError] { myConfig.outputData.outErrors}
    var totalSents: Int {  errorCases.count + myConfig.outputData.outSents.count }
    var totalOutputToks: Int { myConfig.outputData.outSents.reduce(0) {$0 + $1.tokCount}  }
    
    var sentCoverage: String {
        let intermed = 1 - (Double(errorCases.count) / Double(totalSents))
        return String(format: "%.2f", (intermed * 100))
    }
    var tokCoverage: String {
        if toksIn == 0 || totalOutputToks == 0 {
            return " ??? "
        } else {
            return String(
                format: "%.2f", ( Double(totalOutputToks) / Double(toksIn) * 100 )
            )
        }
    }

    func makeSentStartString(num: Int, item: OutputError)-> String{
        let numStr = String(num+1)
        let tokChunk = item.sentence.tokens.prefix(5).joined(separator: " ")
        return "\(numStr): \(tokChunk)"
    }
}
