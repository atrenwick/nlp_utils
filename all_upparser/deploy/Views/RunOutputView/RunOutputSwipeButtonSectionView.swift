//
//  RunOutputSwipeButtonSectionView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI


struct RunOutputSwipeButtonSectionView: View {
    @Environment(AppModel.self) private var model
    
    @Binding var run: RunOutput
    @Binding var runsToCompare: [RunOutput]
    @Binding var alertMessage: String?
    var body:some View {
        NavigationLink {
            RunOutputDetailView( run: $run)
        } label:{
            Text(makeRunLabel(run: run, num: run.num))
                .foregroundStyle(
                    (runsToCompare.map {$0.runID} ).contains(run.runID) ? .green : .orange)
        }
        .contentShape(Rectangle())
        .swipeActions(edge: .leading){
            Button(){
                addRemoveForComparison(run: run)
            } label: {
                Label("Compare", systemImage: "cat")
            }
        }.contentShape(Rectangle())
            .swipeActions(edge: .trailing){
                Button(role: .destructive){
                    deleteRun(runID: run.runID)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
    }
}

extension RunOutputSwipeButtonSectionView {

    /// func to take an already evaluated runID and then do a delete on it, to avoid simultaneous access attempts from getID and deleteItem
    func deleteRun(runID: String){ model.allRunOutputs.removeAll {$0.runID == runID} }
    // add a leading edge swipe to set as run1, run2
    func addRemoveForComparison(run: RunOutput) {
        var existingIDs: [String] = []
        for run in runsToCompare{ existingIDs.append(run.runID) }
        if  existingIDs.contains(run.runID){
            runsToCompare.removeAll {$0.runID == run.runID}
        } else {
            if runsToCompare.count == 2{
                alertMessage = "2 items already present"
            } else {
                runsToCompare.append(run)
            }
        }
    }
    func makeRunLabel(run: RunOutput, num: Int) -> String{
         "Run \(num + 1): \(run.runMetas.sourceFileName) | \(run.runMetas.lang) | \(run.runMetas.safeHeaderAttribs.modelArchitecture) | \(run.runMetas.treebank) | \(run.runMetas.exportFormat)"
    }

}

