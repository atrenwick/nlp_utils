//
//  ImportFileView.swift
//  Tagger
//
//  Created by Adam on 10/09/2026.
//

import SwiftUI
internal import UniformTypeIdentifiers

struct ImportFileViewSection: View {
    @Environment(AppModel.self) internal var model
    @State private var isSelectingFile = false

    var body: some View {
        HStack(spacing: 16) {
            if let localURL = model.fileContainerModel.localSandboxFileURL {
                HStack{
                    Text(localURL.lastPathComponent)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
            }
            Button {
                isSelectingFile = true
            } label: {
                ImportFileButtonLabelView()
            }
            .fileImporter(
                isPresented: $isSelectingFile,
                allowedContentTypes: [.item],//inputFileType.utType, // Accepts any file type
                allowsMultipleSelection: false
            ) { result in
                model.myConfig.processImportRequest(fileContainerModel: model.fileContainerModel, result: result)
            }
        }.onChange(of: model.myConfig.inputConfig.selectedInputFile){
            model.myConfig.updateSelectedLanguage()
        }
    }
}

#Preview {
    @Previewable @State var previewModel: AppModel = AppModel()
    previewModel.fileContainerModel.localSandboxFileURL = URL(fileURLWithPath: "/tmp/sample.xml") // for this to work, need to add return ; if this is deactivated, remove return from next line
    return ImportFileViewSection().environment(previewModel)
}
