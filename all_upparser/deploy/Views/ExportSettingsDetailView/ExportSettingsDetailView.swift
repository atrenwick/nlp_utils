//
//  XMLSettingView.swift
//  Tagger
//
//  Created by Adam on 11/09/2026.
//
import SwiftUI
/// note that this view deliberately uses an if rather than a switch as for xmlCoNLL, both sets of settings are needed
struct ExportSettingsDetailView: View {
    @Environment(AppModel.self) internal var model
    
    var body: some View{
        @Bindable var model = model
        Form {
            if [.xmlConll, .conll, .conllTxt, .conllTidy].contains(model.myConfig.exportConfig.selectedExportFormat){
                Section("CoNLL Settings"){
                    Toggle(isOn: $model.myConfig.exportConfig.includeConllSentIdLine) {
                        Text("Add Conll Meta sent_ID")
                    }
                    Toggle(isOn: $model.myConfig.exportConfig.includeConllSentText) {
                        Text("Add conll meta sent_text")
                    }
                }
            }
            
            if [.xmlConll, .xml].contains(model.myConfig.exportConfig.selectedExportFormat){
                Section("XML Settings"){
                    ExportSettingsDetailXMLView()
                }
            }
        }
    }
}
//#Preview {
//    ExportSettingsDetailView().environment(AppModel())
//}


