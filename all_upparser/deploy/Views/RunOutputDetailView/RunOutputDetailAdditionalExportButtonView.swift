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
    @State var alertMessage: String? //for protocol conformance
    @State var hasAppeared: Bool = true //for protocol conformance
    @State var fileToView: URL? //for protocol conformance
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
