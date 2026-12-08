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

    @State var hasAppeared: Bool = true //for protocol conformance
    @State var fileToView: URL? //for protocol conformance
    @State var alertMessage: String? //for protocol conformance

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
