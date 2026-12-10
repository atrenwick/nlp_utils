//
//  TaggingMainViewMainButtonView.swift
//  Tagger
//
//  Created by Adam on 03/12/2026.
//
import SwiftUI

struct TaggingMainViewMainButtonBodyView: View, MainTagProcessViewHelper {
//    var mainViewUIParams: MainViewUIParams
    
    @Environment(AppModel.self) internal var model
//    @Environment(MainViewParams.self) internal var mainViewParams
    @Environment(MainViewUIParams.self) internal var mainViewUIParams

    var body: some View{
        VStack{
            TaggingMainGoSectionUpperHalfView()
            Button {
                model.runTagging(
                    taggingInProgress: model.mainViewParams.taggingInProgress,
                    isFirstRun: model.mainViewParams.isFirstRun,
                )
            } label: {
                TaggingMainViewProgressButtonView()
            }
            .buttonStyle(.borderedProminent)
            .tint(model.pipelineCache.isLive ? .green : .orange)
            .clipShape(Capsule())
            .controlSize(.large)
            .disabled(model.mainViewParams.taggingInProgress || !model.isPipelineReady)
            .padding()
        }
    }
}
