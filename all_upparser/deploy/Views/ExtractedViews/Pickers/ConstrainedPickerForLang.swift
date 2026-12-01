//
//  ConstrainedPickerForLang.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI

/// Customised picker for languages with constraints on language and onChange modifiers
struct ConstrainedPickerForLangView: View, CustomPickerHelper{
    @Environment(AppModel.self) internal var model
    
    var body: some View{
        @Bindable var model = model
        Picker("Language", selection: $model.myConfig.parsingConfig.selectedLanguage){
            ForEach(availableLanguages){lang in
                Text(lang.displayName.uppercased())
            }
        }
        .onChange(of: model.myConfig.parsingConfig.modelArchitecture) { updateLangAndTB() }
        .onChange(of: model.myConfig.parsingConfig.selectedLanguage) { updateSelectedModel() }
        .onChange(of: model.myConfig.inputConfig.selectedInputFile){ model.myConfig.updateSelectedLanguage() }
    }
}

