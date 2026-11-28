//
//  OutputLinesExtractedView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

/// list of output lines
struct OutputLinesExtractedView: View {
    @Environment(AppModel.self) private var model
    private var visibleSents: [String] { Array(model.outputLines.prefix(50)) }
    
    var body: some View{
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(visibleSents.enumerated()), id: \.offset) { _, line in
                    Text(line.isEmpty ? " " : line)
                        .font(.system(.body, design: .monospaced))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
        }
        .background(Color.gray.opacity(0.08))
        .cornerRadius(8)
    }
}
