//
//  ProcessorStepConfigView.swift
//  Tagger
//
//  Created by Adam on 08/09/2026.
//
import SwiftUI

struct ProcessorStepConfigViewSection: View, StepToggleHelper {
    @Environment(AppModel.self) internal var model
    
    var body: some View {
        @Bindable var model = model
        Form{
            ProcessorStepConfigSectionRetokenisation()
            ProcessorStepConfigurationSentencisationView()
            ProcessorStepConfigLemmatisationView()
            Section(header: Text("Pipeline Execution Steps")) {
                ProcStepConfigExecStepView()
            }
        }
    }
}

#Preview {
    ProcessorStepConfigViewSection().environment(AppModel())
}
