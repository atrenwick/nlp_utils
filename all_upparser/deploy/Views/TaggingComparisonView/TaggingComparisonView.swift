//
//  ComparisonGridOption.swift
//  Tagger
//
//  Created by Adam on 17/11/2026.
//
import Foundation
import SwiftUI

struct TaggingComparisonView: View{
    @Environment(AppModel.self) private var model
    @State var resultSet: [ComparisonElement] = []
    @State var selectedGridOption: ComparisonGridOption = .pos
    let runPair: [RunOutput]

    var body: some View{
        Picker("Show what", selection: $selectedGridOption){
            ForEach(ComparisonGridOption.allCases){option in
                Text(option.rawValue)
            }
        }.pickerStyle(.segmented)
        
        if runPair.count != 2 {
            Text("Runs selected.count != 2")
        } else {
            ScrollView{
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    GridRow {
                        ComparisonGridRowHead(selectedGridOption: selectedGridOption)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    Divider()
                        .gridCellUnsizedAxes(.horizontal)
                    ForEach(AppModel.OutputFunctions.processRunPair(run1: runPair[0], run2: runPair[1])) { item in
                        GridRow {
                            ComparisonGridRowBodyView(selectedGridOption: selectedGridOption, item: item)
                        }
                    }
                }
            }
        }
    }
}
