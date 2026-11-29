//
//  InputTypeView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

/// Picker for input types and its onChange modifiers
struct TaggingMainInputTypeView: View{
    @Environment(AppModel.self) private var model

    var body: some View{
        @Bindable var model = model
        
        Picker("Input type", selection: $model.myConfig.inputConfig.inputFileType){
            ForEach(InputFileType.allCases.sorted {$0.rawValue < $1.rawValue }){fType in
                Text(fType.rawValue)}
        }
        .onChange(of: model.myConfig.inputConfig.inputFileType) { _, newFileType in
            updateInputType(newFileType: newFileType)
        }
    }
}

extension TaggingMainInputTypeView{
    func updateInputType(newFileType: InputFileType){
        switch newFileType{
            case .txt:
                model.myConfig.parsingConfig.runRetokeniser = true
            case .manual:
                model.myConfig.parsingConfig.runRetokeniser = false
            case .conll, .xml, .xmlConll:
                if model.myConfig.inputConfig.detectLanguage, let detectedLang = FileIngestionWorkflow.detectLangInFilename(
                    inputURL: model.fileContainerModel.localSandboxFileURL) {
                    model.myConfig.parsingConfig.selectedLanguage = detectedLang
                }
        }
    }
}
