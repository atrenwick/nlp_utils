//
//  MatchDetectToggleView.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI


/// Toggle for Automatically match, detect filename-type
struct MatchDetectToggleView: View{
     @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Toggle(isOn: $model.myConfig.inputConfig.detectLanguage) {
            Text("Autodetect Language")
        }.onChange(of: model.myConfig.inputConfig.detectLanguage){ model.myConfig.updateSelectedLanguage()}
        .accessibilityIdentifier("DetectLanguageToggle")
        
        Toggle(isOn: $model.myConfig.inputConfig.matchFileNameType) {
            Text("Automatch filename-type")
        }.onChange(of: model.myConfig.inputConfig.matchFileNameType){ _, newValue in
            model.myConfig.updateInputFileType(newValue, fileContainerModel: model.fileContainerModel)}
        
    }
}
