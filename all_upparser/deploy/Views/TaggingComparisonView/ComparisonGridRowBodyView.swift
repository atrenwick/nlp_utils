//
//  ComparisonGridRowBodyView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

struct ComparisonGridRowBodyView: View {
    let selectedGridOption: ComparisonGridOption
    let item: ComparisonElement
    
    var body: some View{
        Text(item.tokID)
        Text(item.form)
        ForEach(0..<2){ thisIndex in
            Text(selectedGridOption.annotations(for: item, index: thisIndex))
            }
        .foregroundStyle(selectedGridOption.annotations(for: item, index: 0) == selectedGridOption.annotations(for: item, index: 1) ? .green : .orange )
    }
}
