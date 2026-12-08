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

    var body: some View{
        @Bindable var model = model
        Picker("Show what", selection: $model.myConfig.taggingCompModel.selectedGridOption){
            ForEach(ComparisonGridOption.allCases){option in
                Text(option.rawValue)
            }
        }.pickerStyle(.segmented)
        
        if model.myConfig.taggingCompModel.runPair.count != 2 {
            Text("Runs selected.count != 2")
        } else {
            ScrollView{
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    GridRow {
                        ComparisonGridRowHead(selectedGridOption: model.myConfig.taggingCompModel.selectedGridOption)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    Divider()
                        .gridCellUnsizedAxes(.horizontal)
                    ForEach(model.myConfig.taggingCompModel.processRunPair()) { item in
                        GridRow {
                            ComparisonGridRowBodyView(selectedGridOption: model.myConfig.taggingCompModel.selectedGridOption, item: item)
                        }
                    }
                }
            }
        }
    }
}
