//
//  RunSelectorView.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI

// Sheet to appear to choose a previous run to load
struct RunSelectorView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(AppModel.self) internal var model
    let onSelect: (URL) -> Void
    
    var body: some View {
        NavigationStack {
            List(model.runHelpers, id:\.self.jsonFile){helper in
                Button {
                    onSelect(helper.jsonFile)
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        let descTexts = helper.descTexts()
                        Text(descTexts[0])
                            .font(.headline)
                            .foregroundColor(.primary)
                        Text(descTexts[1])
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Load saved run")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                model.loadRunSummaries()
            }
        }
    }
}
