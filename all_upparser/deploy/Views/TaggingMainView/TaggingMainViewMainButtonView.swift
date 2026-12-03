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
            TaggingMainGoSectionUpperHalfView(
                currentStatus: $mainViewParams.currentStatus,
                isLoading: $mainViewParams.isLoading,
                loadedCount: $mainViewParams.loadedCount,
                loadStatus: $mainViewParams.loadStatus,
                myConfig: $model.myConfig,
                isPipelineReady: model.isPipelineReady,
                loadTotal: model.loadTotal,
                missingReqsMessage: model.missingReqsMessage,
            )
            Button {
                runTagging(
                    taggingInProgress: $mainViewParams.taggingInProgress,
                    isFirstRun: $mainViewParams.isFirstRun,
                )
            } label: {
                TaggingMainViewProgressButtonView(
                    taggingInProgress: mainViewParams.taggingInProgress,
                    currentPipelineDesc: $mainViewParams.currentPipelineDesc,
                    currentPipelineLoaded: $mainViewParams.currentPipelineLoaded
                )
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
