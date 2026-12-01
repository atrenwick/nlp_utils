//
//  RunOutputDetailMainContentView.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI

struct RunOutputDetailMainContentView: View{
    @Environment(AppModel.self) internal var model
    let run: RunOutput
    let fileToView: URL?
    var body: some View{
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
    }
}
