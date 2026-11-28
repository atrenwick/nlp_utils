//
//  ChildViews.swift
//  Tagger
//
//  Created by Adam on 10/09/2026.
// :: child views which get rendered in parent view :: all have ViewSection as part of name

import SwiftUI

/// set name of file to export
struct FileNameInputSectionView: View {
    // contains TextField for entering name of file to export
    @Environment(AppModel.self) private var model
    @FocusState private var isFocused: Bool
    
    var body: some View {
        @Bindable var model = model
        HStack{
            TextField("File name", text: $model.myConfig.exportConfig.fileName)
                .textInputAutocapitalization(TextInputAutocapitalization.never)
                .autocorrectionDisabled()
                .onChange(of: model.myConfig.exportConfig.fileName) { _, newValue in
                    let cleaned = model.myConfig.exportConfig.fileName.sanitizedFileName
                    if cleaned != newValue {
                        model.myConfig.exportConfig.fileName = cleaned
                    }
                }
                .focused($isFocused)
                .submitLabel(.done)
                .onSubmit {
                    isFocused = false
                }
            Text(model.myConfig.exportConfig.selectedExportFormat.fileExtension).foregroundStyle(.secondary)
        }
    }
}

extension FileNameInputSectionView{
    func getFullURL(in folderURL: URL) -> URL {
        @Bindable var model = model
        // 1. Fallback to a default name if user left it blank
        let cleanName = model.myConfig.exportConfig.fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = cleanName.isEmpty ? "Untitled" : cleanName
        return folderURL
            .appendingPathComponent(finalName)
            .appendingPathExtension("json")
    }
}
