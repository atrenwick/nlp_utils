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
    @State var hasAppeared: Bool = false
    @State var fileToView: URL? =   nil
    @State var alertMessage: String?
    @State var additionalExportFormat: ExportFormat = .conll
    @State var savedURL: URL?
    
    var body: some View {
        NavigationStack{
            Form{
                RunOutputDetailMainContentView(run: run, fileToView: fileToView)
                RunOutputDetailAdditionalExportView(
                    additionalExportFormat: $additionalExportFormat,
                    alertMessage: $alertMessage,
                    run: run
                )
                RunOutputDetailMakeDictSectionView(run: run, savedURL: $savedURL)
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

