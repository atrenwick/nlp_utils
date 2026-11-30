//
//  RunOutputDetailView.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI

struct RunOutputDetailView: View{
    @Environment(\.openURL) var openURL
    @Environment(AppModel.self) internal var model
    
    @Binding var run: RunOutput
    @State var hasAppeared: Bool = false
    @State var fileToView: URL? =   nil
    @State var alertMessage: String?
    @State var additionalExportFormat: ExportFormat = .conll
    @State var sentDictOutput: Dictionary<String,[String:ConsolidatedToken]> = [:]
    @State var savedURL: URL?
    var exportFormatShowCases: [ExportFormat]{
        ExportFormat.allCases.filter { format in
            format != model.myConfig.exportConfig.selectedExportFormat
        }
    }
    
    var body: some View {
        NavigationStack{
            Form{
                Section("Run \(run.asShortUUID)"){
                    if model.myConfig.inputConfig.inputFileType == .manual{
                        NavigationLink(destination: BuiltSentsViewerView()
                        ){
                            Text("Input sents")
                        }
                    } else {
                        NavigationLink(destination: FileViewerView(fileURL: run.runMetas.sourceFileURL)) {
                            Text("Input file : \(run.runMetas.sourceFileName)")
                        }
                    }
                    //inspect output file/s
                    if model.runOutputFileList.count == 1 {
                        NavigationLink(destination: FileViewerView(fileURL: fileToView)) {
                            Text("Output : \(run.runMetas.outputFileName)")
                        }
                    } else {
                        NavigationLink(destination: OutputFileListView()){
                            Text("Output files")
                        }
                    }
                    NavigationLink(destination: RunErrorSummaryView(myConfig: model.myConfig, toksIn: run.runData.tokCount)){
                        Text("Coverage :: \(model.myConfig.outputData.outErrors.count) errors")}
                    Text("Sentence count : \(run.runData.sents.count)")
                    Text("Tok count : \(run.runData.tokCount)")
                    Text("Language : \(run.runMetas.lang)")
                    Text("Treebank : \(run.runMetas.treebank)")
                }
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
                Section("Dictionary"){
                    HStack{
                        Text("make dict")
                        Spacer()
                        Button {
                            do {
                                savedURL = try model.runXMLWriter(run: run)
                            } catch {
                                error
                                print("Error caught @ 180")
                            }
                        } label : {
                            Text("ExportConsolidated")
                        }
                    }.buttonStyle(.borderedProminent)
                }
            }
            .toolbar{
                ToolbarItem(placement: .topBarTrailing) {
                    ToolbarSaveButtonView(run: run, alertMessage: $alertMessage)
                }
            }
            .onAppear{
                if hasAppeared == false{
                    hasAppeared = true
                    if let hasURL = run.runMetas.savedURL{
                        model.runOutputFileList.append(
                            OutputFileListHelper(
                                id: UUID(),
                                runID: run.runMetas.runID,
                                url: hasURL
                            )
                        )
                        fileToView = hasURL
                    }
                }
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
