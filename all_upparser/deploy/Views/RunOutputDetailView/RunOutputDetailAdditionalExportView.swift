//
//  RunOutputDetailAdditionalExportView.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//

import SwiftUI
struct RunOutputDetailAdditionalExportView: View, ExportHelper {
    @Environment(AppModel.self) internal var model
    
    @State var hasAppeared: Bool = true
    @State var fileToView: URL?

    @Binding var additionalExportFormat: ExportFormat
    @Binding var alertMessage: String?
    let run: RunOutput
    var body: some View{
        Section("Additional Export"){
            HStack{
                Picker("Format", selection: $additionalExportFormat) {
                    ForEach(exportFormatShowCases) { format in
                        Text(format.rawValue)
                    }
                }
                Spacer()
                RunOutputDetailAdditionalExportButtonView( additionalExportFormat: $additionalExportFormat, alertMessage: $alertMessage, run: run)
            }
        }
    }
}
