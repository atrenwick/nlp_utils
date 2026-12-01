//
//  ProcessorStepConfigSectionRetokenisation.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI
struct ProcessorStepConfigSectionRetokenisation: View{
    @Environment(AppModel.self) private var model

    var body: some View{
        @Bindable var model = model
        Section("Retokenisation"){
            Toggle("0. Retokenisation", isOn: $model.myConfig.parsingConfig.runRetokeniser)
            Group{
                Picker("Tokenizing method", selection: $model.myConfig.parsingConfig.tokenizingMethod) {
                    ForEach(TokenizingMethod.allCases.dropLast().sorted {$0.rawValue < $1.rawValue} ){tokMethod in
                        Text(tokMethod.rawValue)
                    }
                }
            }
            .disabled(!model.myConfig.parsingConfig.runRetokeniser)
            .foregroundStyle(model.myConfig.parsingConfig.runRetokeniser ? .primary : .secondary)
            
        }
    }
}
