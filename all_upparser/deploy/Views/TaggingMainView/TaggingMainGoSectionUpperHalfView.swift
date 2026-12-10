//
//  GoSectionUpperHalf.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

///BigGoButtonReadinessExtractedView is the alert section that appears based on `missingReqsMessage` which is a calculated property
struct TaggingMainGoSectionUpperHalfView: View{
//    @Environment(MainViewParams.self) internal var mainViewParams
    @Environment(AppModel.self) internal var model
    
    var body: some View {
        @Bindable var mainViewParams = model.mainViewParams
        @Bindable var model = model
        /// this has calculated property auto-hiding, showing, based on config ; same value (de)activates the button, in its own view
        TaggingMainViewBigGoButtonReadinessView(
            isPipelineReady: model.isPipelineReady,
            missingReqsMessage: model.missingReqsMessage
        )
        if model.myConfig.viewSettings.showLoadProgress  {
            VStack {
                ProgressView(
                    value: mainViewParams.isLoading ? Double(mainViewParams.loadedCount) : 0.0,
                    total: Double(model.loadTotal)
                )
                HStack{
                    Text(mainViewParams.loadStatus)
                    ProgressView()
                        .progressViewStyle(.circular)
                }
            }
        }
        if model.myConfig.viewSettings.showProcessingProgress {
            PipelineProcessingProgressView(myConfig: $model.myConfig, currentStatus: $mainViewParams.currentStatus).id("processingProgressView")
        }
    }
}
