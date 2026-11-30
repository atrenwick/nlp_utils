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
    
    var body:some View {
        NavigationLink {
            RunOutputDetailView( run: $run)
        } label:{
            Text(model.makeRunLabel(run: run, num: run.num))
                .foregroundStyle(
                    (model.runsToCompare.map {$0.runID} ).contains(run.runID) ? .green : .orange)
        }
        .contentShape(Rectangle())
        .swipeActions(edge: .leading){
            Button(){
                model.addRemoveForComparison(run: run)
            } label: {
                Label("Compare", systemImage: "cat")
            }
        }.contentShape(Rectangle())
            .swipeActions(edge: .trailing){
                Button(role: .destructive){
                    model.deleteRun(runID: run.runID)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
    }
}
