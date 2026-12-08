//
//  TaggingMainViewMainButtonView.swift
//  Tagger
//
//  Created by Adam on 03/12/2026.
//
import SwiftUI

struct TaggingMainViewMainButtonBodyView: View, MainTagProcessHelper{
    @Environment(AppModel.self) internal var model
    @Environment(MainViewParams.self) internal var mainViewParams
    var body: some View{
        @Bindable var model = model
        @Bindable var mainViewParams = mainViewParams
        VStack{
            TaggingMainGoSectionUpperHalfView()
            Button {
                runTagging(
                    taggingInProgress: $mainViewParams.taggingInProgress,
                    isFirstRun: $mainViewParams.isFirstRun,
                )
            } label: {
                TaggingMainViewProgressButtonView()
            }
            .buttonStyle(.borderedProminent)
            .tint(bigButtonColor)
            .clipShape(Capsule())
            .controlSize(.large)
            .disabled(mainViewParams.taggingInProgress || !model.isPipelineReady)
            .padding()
        }
    }
}
