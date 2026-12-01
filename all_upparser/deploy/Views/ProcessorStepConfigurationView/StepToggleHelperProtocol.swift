//
//  StepToggleHelper.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI


protocol StepToggleHelper{
    var model: AppModel { get }
}

extension StepToggleHelper{
    
    func resolveClash<T: CaseIterable & Equatable>(changed: T, other: inout T) {
        guard changed == other,
              let replacement = T.allCases.first(where: { $0 != changed })
        else { return }
        other = replacement
    }
    func toggleBinding(for step: PipelineStep) -> Binding<Bool>{
        Binding(
            get: { model.myConfig.parsingConfig.isStepActive(step) },
            set: { model.myConfig.parsingConfig.setStep(step, isOn: $0) }
        )
    }
}
