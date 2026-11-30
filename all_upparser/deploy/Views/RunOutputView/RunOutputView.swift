//
//  RunOutputView.swift
//  Tagger
//
//  Created by Adam on 11/09/2026.
//
import SwiftUI

// overview list of runs == parent
struct RunOutputView: View {
    @Environment(AppModel.self) private var model
    @State var showImporter: Bool = false
    
    var body: some View {
        @Bindable var model = model
        NavigationStack{
            VStack{
                if model.allRunOutputs.count == 0 {
                    Text("No previous runs for this session\nTo load saved runs, use Load")
                } else {
                    Form{
                        ForEach($model.allRunOutputs){$run in
                            RunOutputSwipeButtonSectionView(run: $run)
                        }// end of for each
                    Section{
                        NavigationLink {
                            TaggingComparisonView(runPair: model.runsToCompare)
                        } label: {
                            Text("Tagging comp view \(model.runsToCompare.count)")
                        }
                    }
                }
                }
            }
            // toolbar goes inside the navstack and the sheet its action button will call
            .toolbar{
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showImporter = true
                    } label: {
                        Text("Load")
                    }
                }
            }
            .alert("Error !",
                   isPresented: Binding(
                    get: { model.runComparisonAlertMessage != nil},
                    set: {if !$0 {model.runComparisonAlertMessage = nil} } )
            ) { Button("OK", role: .cancel) { }
            } message: { Text(model.runComparisonAlertMessage ?? "") }
                .sheet(isPresented: $showImporter) {
                    RunSelectorView { selectedURL in
                        model.safelyProcessRunURL(selectedURL: selectedURL )
                    }
                }
        }
    }
}
