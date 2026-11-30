//
//  ImportFileView.swift
//  Tagger
//
//  Created by Adam on 10/09/2026.
//

import SwiftUI
internal import UniformTypeIdentifiers

struct ImportFileViewSection: View {
    @Bindable var fileContainerModel: SourceFileContainerModel
    @State private var isSelectingFile = false
    @Binding var myConfig: TaggerConfig
    var body: some View {
        HStack(spacing: 16) {
            if let localURL = fileContainerModel.localSandboxFileURL {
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
                ImportFileButtonLabelView(fileContainerModel: fileContainerModel)
            }
            .fileImporter(
                isPresented: $isSelectingFile,
                allowedContentTypes: [.item],//inputFileType.utType, // Accepts any file type
                allowsMultipleSelection: false
            ) { result in
                myConfig.processImportRequest(fileContainerModel: fileContainerModel, result: result)
            }
        }.onChange(of: myConfig.inputConfig.selectedInputFile){
            myConfig.updateSelectedLanguage()
        }
    }
}

#Preview {
    @Previewable @State var myConfig: TaggerConfig = TaggerConfig()
    @Previewable var fileContainerModel = SourceFileContainerModel()
    fileContainerModel.localSandboxFileURL = URL(fileURLWithPath: "/tmp/sample.xml") // for this to work, need to add return ; if this is deactivated, remove return from next line
    return ImportFileViewSection(fileContainerModel: fileContainerModel, myConfig: $myConfig)
}
