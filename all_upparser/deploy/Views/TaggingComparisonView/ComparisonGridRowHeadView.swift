//
//  ComparisonGridRowHead.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

struct ComparisonGridRowHead: View{
    let selectedGridOption: ComparisonGridOption
    var body: some View{
        Text("TokID").bold()
        Text("Form").bold()

        ForEach(selectedGridOption.colHeaderValues, id: \.self) { Text($0).bold() }
    }
}

