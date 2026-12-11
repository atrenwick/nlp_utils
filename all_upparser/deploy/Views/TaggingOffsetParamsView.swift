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
            Toggle(isOn: $model.mainViewParams.usePreviousRun) {
                Text("Restart last interrupted")
            }
            .onChange(of: model.mainViewParams.usePreviousRun){_, newValue in
                if newValue == true && model.previousResumable {
                    model.requestedOffset = model.previousRun[0].runMetas.processedCount
                }
            }
            .disabled(model.previousResumable == false)
            
            HStack{Text("Start from sentence…")
                TextField("Add sent number", value: $model.requestedOffset, format: .number)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.decimalPad)
            }
        }
    }
}
