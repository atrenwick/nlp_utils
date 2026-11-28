//
//  TaggingOffsetParamsView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

/// View to specify where to start processing sents : @ sent0, 1, 2…
struct TaggingOffsetParamsView: View{
    @Environment(AppModel.self) private var model

    var body: some View{
        @Bindable var model = model
        Form {
            Toggle(isOn: $model.usePreviousRun) {
                Text("Restart last interrupted")
            }
            .onChange(of: model.usePreviousRun){_, newValue in
                if newValue == true && previousResumable {
                    model.requestedOffset = previousRun[0].runMetas.processedCount
                }
            }
            .disabled(previousResumable == false)
            
            HStack{Text("Start from sentence…")
                TextField("Add sent number", value: $model.requestedOffset, format: .number)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.decimalPad)
            }
        }
    }
}


extension TaggingOffsetParamsView{
    /// is there a previous run which might be able to be resumed
    var previousRun: [RunOutput] {
        if model.allRunOutputs.count == 0 {
            return []
        } else if model.allRunOutputs.count == 1 {
            return model.allRunOutputs
        } else {
            let sorted = model.allRunOutputs.sorted {$0.runMetas.safeHeaderAttribs.taggingDate < $1.runMetas.safeHeaderAttribs.taggingDate}
            if let mostRecent = sorted.last{
                return [mostRecent]
            } else {
                return []
            }
        }
    }
    /// determine if a previous run that does exist is actually resumable
    var previousResumable: Bool {
        if previousRun.count >= 1  && previousRun[0].runMetas.processingStatus.interruptRequested == "True" {
            return true
        } else {
            return false
        }
    }
    

}
