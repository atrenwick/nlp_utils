//
//  AdditionalExportButton.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI

struct RunOutputDetailAdditionalExportButtonView: View, ExportHelper{
        
    @Environment(AppModel.self) internal var model
    @Binding var additionalExportFormat: ExportFormat
    @Binding var alertMessage: String?
    @State var hasAppeared : Bool = true 
    @State var fileToView: URL? // make state var for protocol compliance and settability
    let run: RunOutput
    var body: some View{
        Button {
            coordinateAdditionalExports(
                run: run,
                additionalExportFormat: additionalExportFormat,
                processingStatus: model.myConfig.progressConfig.processingStatus
            )
        } label: {
            Text("Export")
        }
        .tint(.green)
        .buttonStyle(.borderedProminent)
    }
}
