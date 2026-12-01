//
//  ProcessorStepConfigLemmatisationView.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI

struct ProcessorStepConfigLemmatisationView: View, StepToggleHelper {
    @Environment(AppModel.self) internal var model
    
    var body: some View {
        @Bindable var model = model
        
        Toggle(isOn: toggleBinding(for: PipelineStep.step3)){
            Text("3. Lemmatisation ")
        }
        .onChange(of: model.myConfig.parsingConfig.getSecLems){
            if model.myConfig.parsingConfig.isStepActive(PipelineStep.step3) == false && model.myConfig.parsingConfig.getSecLems == true {
                model.myConfig.parsingConfig.maxPipelineStep = PipelineStep.step3
            }
        }
        Toggle("    Get additional lemmas", isOn: $model.myConfig.parsingConfig.getSecLems)
            .onChange(of: model.myConfig.parsingConfig.isStepActive(PipelineStep.step3)){
                if model.myConfig.parsingConfig.isStepActive(PipelineStep.step3) == false {
                    model.myConfig.parsingConfig.getSecLems = false}
            }
        Picker("    Primary method", selection: $model.myConfig.parsingConfig.priLemSource){
            ForEach(LemmaSource.allCases){lsource in
                Text(lsource.displayName)
            }
        }
        .onChange(of: model.myConfig.parsingConfig.secLemSource) { _, newValue in
            resolveClash(changed: newValue, other: &model.myConfig.parsingConfig.priLemSource) }
        
        Picker("    Secondary method", selection: $model.myConfig.parsingConfig.secLemSource){
            ForEach(LemmaSource.allCases){lsource in
                Text(lsource.displayName)
            }
        }
        .onChange(of: model.myConfig.parsingConfig.priLemSource) { _, newValue in
            resolveClash(changed: newValue, other: &model.myConfig.parsingConfig.secLemSource) }
    }
}

