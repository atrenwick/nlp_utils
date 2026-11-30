//
//  ChooseInputFileExtractedView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//

import SwiftUI
internal import UniformTypeIdentifiers

// Choose the source file to get, parse
struct ChooseInputFileExtractedView: View {
    @Environment(AppModel.self) private var model
    @State private var isSelectingFile: Bool = false
    
    var body: some View {
        @Bindable var model = model
        HStack {
            Text("Source:")
            Spacer()
            Text(model.myConfig.inputConfig.selectedInputFile?.lastPathComponent ?? "Not Selected")
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Button {
                isSelectingFile = true
            } label: {
                Image(systemName: model.myConfig.inputConfig.selectedInputFile == nil ? "folder" : "arrow.triangle.2.circlepath")
            }
        }
        // Folder Selection System Sheet
        .fileImporter(
            isPresented: $isSelectingFile,
            allowedContentTypes: [.json, .plainText, .xml, .item],
            allowsMultipleSelection: false
        ) { result in
            model.myConfig.inputConfig.processImportAttempt(result: result)
        }
    }
}
