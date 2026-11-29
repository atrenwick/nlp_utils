//
//  ExportSettingsDetailXMLView.swift
//  Tagger
//
//  Created by Adam on 29/11/2026.
//
import SwiftUI

struct ExportSettingsDetailXMLView: View{
    @Environment(AppModel.self) internal var model
    @FocusState var isFocused

    var body: some View{
        @Bindable var model = model

        Section("XML Settings"){
            TextField("XML Author", text: $model.myConfig.exportConfig.xmlAuthorName)
                .textInputAutocapitalization(TextInputAutocapitalization.never)
                .autocorrectionDisabled()
                .onChange(of: model.myConfig.exportConfig.xmlAuthorName) { _, newValue in
                    let cleaned = model.myConfig.exportConfig.xmlAuthorName.xmlEscaped
                    if cleaned != newValue {
                        model.myConfig.exportConfig.xmlAuthorName = cleaned
                    }
                }
                .focused($isFocused)
                .submitLabel(.done)
                .onSubmit {
                    isFocused = false
                }
            TextField("XML Title", text: $model.myConfig.exportConfig.xmlTitle)
                .textInputAutocapitalization(TextInputAutocapitalization.never)
                .autocorrectionDisabled()
                .onChange(of: model.myConfig.exportConfig.xmlTitle) { _, newValue in
                    let cleaned = model.myConfig.exportConfig.xmlTitle.xmlEscaped
                    if cleaned != newValue {
                        model.myConfig.exportConfig.xmlTitle = cleaned
                    }
                }
                .focused($isFocused)
                .submitLabel(.go)
                .onSubmit {
                    isFocused = false
                }
        }
    }
    
}
