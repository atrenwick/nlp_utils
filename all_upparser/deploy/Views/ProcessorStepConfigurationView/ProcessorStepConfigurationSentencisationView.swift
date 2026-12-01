//
//  ProcessorStepConfigurationSentencisationView.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//

import SwiftUI
struct ProcessorStepConfigurationSentencisationView: View {
    @Environment(AppModel.self) private var model
    
    var body: some View {
        @Bindable var model = model
        Section("Sentencisation"){
            
            Toggle("1. Resentencise", isOn: $model.myConfig.parsingConfig.runResentenciser)
            Group{
                Picker("2 Sentencising method", selection: $model.myConfig.parsingConfig.sentencizingMethod) {
                    ForEach(SentencizingMethod.allCases.sorted {$0.rawValue < $1.rawValue} ){sentMethod in
                        Text(sentMethod.tidyName)
                    }
                }
            }
            .disabled(!model.myConfig.parsingConfig.runResentenciser)
            .foregroundStyle(model.myConfig.parsingConfig.runResentenciser ? .primary : .secondary)
        }
    }
}

#Preview {
    @Previewable @State var previewModel: AppModel = AppModel()
    ProcessorStepConfigurationSentencisationView().environment(previewModel)
}
