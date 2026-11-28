//
//  GoSectionUpperHalf.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI


///BigGoButtonReadinessExtractedView is the alert section that appears based on `missingReqsMessage` which is a calculated property
struct TaggingMainGoSectionUpperHalfView: View{
    @Binding var currentStatus: String
    @Binding var isLoading: Bool
    @Binding var loadedCount: Int
    @Binding var loadStatus: String
    @Binding var myConfig: TaggerConfig
    
    let isPipelineReady: Bool
    let loadTotal: Int
    let missingReqsMessage: String
    
    var body: some View {
        /// this has calculated property auto-hiding, showing, based on config ; same value (de)activates the button, in its own view
        TaggingMainViewBigGoButtonReadinessView(
            isPipelineReady: isPipelineReady,
            missingReqsMessage: missingReqsMessage
        )
        if myConfig.viewSettings.showLoadProgress  {
//            Text("part2")
            VStack {
                ProgressView(
                    value: isLoading ? Double(loadedCount) : 0.0,
                    total: Double(loadTotal)
                )
                HStack{
                    Text(loadStatus)
                    ProgressView()
                        .progressViewStyle(.circular)
                }
            }
        }
        if myConfig.viewSettings.showProcessingProgress {
            PipelineProcessingProgressView(myConfig: $myConfig, currentStatus: $currentStatus).id("processingProgressView")
        }
    }
}





