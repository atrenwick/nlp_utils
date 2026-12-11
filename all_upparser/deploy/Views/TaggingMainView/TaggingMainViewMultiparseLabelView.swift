//
//  TaggingMainViewMultiparseLabelView.swift
//  Tagger
//
//  Created by Adam on 03/12/2026.
//
import SwiftUI

struct TaggingMainViewMultiparseLabelView: View{
    @Environment(AppModel.self) internal var model
    var body: some View{
        HStack{
            Text("Multiparses")
            Spacer()
            Image(systemName: "\(model.myConfig.parsingConfig.pipelineRequests.count).circle.fill" )
        }.foregroundStyle( model.mainViewParams.currentMode == .multi ? .green : .blue )

    }
}
