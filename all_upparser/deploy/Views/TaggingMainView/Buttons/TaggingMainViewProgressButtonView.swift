//
//  TaggingProgressButtonExtractedView.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//

import SwiftUI

/// visual of the button to push to run the pipeline
struct TaggingMainViewProgressButtonView: View{
    @Environment(AppModel.self) private var model
//    @Environment(MainViewParams.self) internal var mainViewParams
    var previous: Int = 0

    var body: some View {
        @Bindable var mainViewParams = model.mainViewParams
        Group {
            VStack {
                HStack {
                    Image(systemName: mainViewParams.taggingInProgress ? "progress.indicator" : "play.fill")
                        .symbolEffect(.rotate, options: .repeating, isActive: mainViewParams.taggingInProgress)
                    Text(mainViewParams.taggingInProgress ? "Running" : "Run")
                        .fontWeight(.semibold)
                }
                if mainViewParams.currentPipelineLoaded, let loadedDesc = mainViewParams.currentPipelineDesc {
                    HStack{
                        Text(loadedDesc.lang.uppercased())
                        Spacer()
                        Text(loadedDesc.tb)
                        Spacer()
                        Text(loadedDesc.llm)
                        Spacer()
                        Text(loadedDesc.tok)
                    }
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
        }
    }
}
