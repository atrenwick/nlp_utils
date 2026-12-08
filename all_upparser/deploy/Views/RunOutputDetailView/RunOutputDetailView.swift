//
//  RunOutputDetailView.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI

struct RunOutputDetailView: View, ExportHelper {
    @Environment(\.openURL) var openURL
    @Environment(AppModel.self) internal var model

    @Binding var run: RunOutput
    @State var hasAppeared: Bool = true //for protocol conformance
    @State var fileToView: URL? =   nil // only needs to exist in UI?????
    @State var alertMessage: String?
    
    var body: some View {
        @Bindable var model = model
        NavigationStack{
            Form{
                RunOutputDetailMainContentView(run: run, fileToView: fileToView)
                RunOutputDetailAdditionalExportView(
                    additionalExportFormat: $model.myConfig.exportConfig.additionalExportFormat,
                    alertMessage: $alertMessage,
                    run: run
                )
                RunOutputDetailMakeDictSectionView(run: run, savedURL: $model.myConfig.exportConfig.savedURL)
            }
            .toolbar{
                ToolbarItem(placement: .topBarTrailing) {
                    ToolbarSaveButtonView(run: run, alertMessage: $alertMessage)
                }
            }
            .onAppear{ runOutputOnAppearActions(run: run)
            }
        }
        .alert(
            "Error",
            isPresented: Binding(
                get: {alertMessage != nil},
                set: {if !$0 {alertMessage = nil}}
            )
        ) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage ?? "")
        }
        .onAppear {
            run.runMetas.unread = false
        }
    }
}

