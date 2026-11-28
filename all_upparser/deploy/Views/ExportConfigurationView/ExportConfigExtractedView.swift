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

    var body: some View {
        @Bindable var model = model
        Section("Export Configuration") {
            ExportTypePickerView()
            FileNameInputSectionView()
            ChooseOutputDestinationView(isSelectingFolder: $isSelectingFolder)
            NavigationLink(xmlSettingDisplayText){ ExportSettingsDetailView() }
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


extension ExportConfigExtractedView{
    func processFolderChange(result : Result<[URL], any Error>){
        switch result {
        case .success(let urls):
            if let url = urls.first {
                // Gain security access to folder
                if url.startAccessingSecurityScopedResource() {
                    model.myConfig.exportConfig.targetFolderURL = url
                }
            }
        case .failure(let error):
            print("Folder selection error: \(error.localizedDescription)")
        }
    }
    
    var xmlSettingDisplayText: String{
        switch model.myConfig.exportConfig.selectedExportFormat {
        case .xml:
            return "XML Settings"
        case .xmlConll:
            return "XML-CoNLL settings"
        case .conll, .conllTxt, .conllTidy:
            return "CoNLL settings"
        }
    }
}




protocol ExportHelper {
    // since model == class, get gets the reference, so we can read ; and since we have a class, mutating changes what's stored at the referenced address rather than the model
    // if model were a struct, we could still get, but mutate would change the value in the struct, and would fail, as get can't rebind to a different object
    var model: AppModel { get }
    }

extension ExportHelper {
    
    /// Re-assign default bookmark URL back to the config instance to reset dir
    func setOutputDirTo(_ dir: ResetDirOption) {
        switch dir {
            case .defaultvalue:
                model.myConfig.exportConfig.targetFolderURL = PipelineServices.ExporterService.resolveDefaultBookmark()
            case .sandbox:
                model.myConfig.exportConfig.targetFolderURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        }
    }
    
}
