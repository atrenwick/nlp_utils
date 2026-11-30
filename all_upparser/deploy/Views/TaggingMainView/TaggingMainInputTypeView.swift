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
            model.myConfig.updateInputType(newFileType: newFileType, fileContainerModel: model.fileContainerModel)
        }
    }
}
