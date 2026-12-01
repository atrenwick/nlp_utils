//
//  ProcStepConfigExecStepView.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI

struct ProcStepConfigExecStepView: View, StepToggleHelper {
    @Environment(AppModel.self) internal var model

    var body: some View{
        @Bindable var model = model

        ForEach(PipelineStep.allCases.suffix(2)) { step in
            Toggle(isOn: toggleBinding(for: step)) {
                Text(step.title)
                    .foregroundColor(model.myConfig.parsingConfig.isStepActive(step) ? .primary : .secondary)
            }
        }
    }
}
