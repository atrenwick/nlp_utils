//
//  ChooseOutputDestinationView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

struct ChooseOutputDestinationView: View {
    @Environment(AppModel.self) internal var model
    @Binding var isSelectingFolder: Bool
    var body: some View{
        HStack {
            Text("Destination:")
            Spacer()
            Text(model.myConfig.exportConfig.targetFolderURL?.lastPathComponent ?? "Not Selected")
                .foregroundColor(.secondary)
            Button("Choose...") {
                isSelectingFolder = true
            }
        }.contentShape(Rectangle())
            .swipeActions(edge: .leading){
                let generator = UIImpactFeedbackGenerator(style: .medium)
                ExportConfigSwipeButtonView(generator: generator)
            }
    }
}
