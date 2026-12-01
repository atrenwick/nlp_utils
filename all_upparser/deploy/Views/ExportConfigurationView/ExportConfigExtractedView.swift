//
//  ExportConfigViewSection.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI
internal import UniformTypeIdentifiers

///choose where to export files
struct ExportConfigExtractedView: View & ExportHelper {
    
    @Environment(AppModel.self) internal var model
    @State private var isSelectingFolder: Bool = false
    @State private var isProcessing: Bool = false
    @State var hasAppeared: Bool = true
    @State var fileToView: URL?
    @State var alertMessage: String?

    var body: some View {
        @Bindable var model = model
        Section("Export Configuration") {
            ExportTypePickerView()
            FileNameInputSectionView()
            ChooseOutputDestinationView(isSelectingFolder: $isSelectingFolder)
            NavigationLink(
                model.myConfig.exportConfig.selectedExportFormat.xmlSettingDisplayText
            ){ ExportSettingsDetailView() }
        }
        /// Folder Selection System Sheet
        .fileImporter(
            isPresented: $isSelectingFolder,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            processFolderChange(result: result)
        }
    }
}
//#Preview {
//    @Previewable @State var myConfig: TaggerConfig = TaggerConfig()
//    ExportConfigViewSection(myConfig: $myConfig)
//}

