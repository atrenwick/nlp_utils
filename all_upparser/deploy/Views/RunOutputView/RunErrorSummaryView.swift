//
//  RunErrorSummaryView.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI

struct RunErrorSummaryView: View, RunErrorHelper {
    let myConfig: TaggerConfig
    let toksIn: Int
    
    var body: some View{
        Form{
            Text("Sents: \(errorCases.count) errors in \(totalSents) sents -> \(sentCoverage) % coverage")
            Text("Toks: \(toksIn) in -> \(totalOutputToks) out :: \(tokCoverage) %")
            ForEach(errorCases.enumerated(), id: \.offset){(num,item) in
                VStack{
                    Text(makeSentStartString(num: num, item: item))
                    HStack{
                        Text(item.errorType.rawValue)
                        Text("Toks: \(item.tokCount) :: Subtoks: \(item.subtokCount)")
                    }
                }
            }
        }
    }
}

