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
    @State var runsToCompare: [RunOutput] = []
    @State var alertMessage: String?
    var body: some View {
        @Bindable var model = model
        NavigationStack{
            VStack{
                if model.allRunOutputs.count == 0 {
                    Text("No previous runs for this session\nTo load saved runs, use Load")
                } else {
                    Form{
                        ForEach($model.allRunOutputs){$run in
                            RunOutputSwipeButtonSectionView(
                                run: $run,
                                runsToCompare: $runsToCompare,
                                alertMessage: $alertMessage
                            )
                        }// end of for each
                    Section{
                        NavigationLink {
                            TaggingComparisonView(runPair: runsToCompare)
                        } label: {
                            Text("Tagging comp view \(runsToCompare.count)")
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
                    get: {alertMessage != nil},
                    set: {if !$0 {alertMessage = nil} } )
            ) { Button("OK", role: .cancel) { }
            } message: { Text(alertMessage ?? "") }
                .sheet(isPresented: $showImporter) {
                    RunSelectorView { selectedURL in
                        safelyProcessRunURL(selectedURL: selectedURL )
                    }
                }
        }
    }
}

extension RunOutputView {
    func safelyProcessRunURL(selectedURL: URL){
        do {
            let data = try Data(contentsOf: selectedURL)
            let loadedResult = try JSONDecoder().decode(RunOutput.self, from: data)
            model.allRunOutputs.append(loadedResult)
        } catch {
            print("Failed to decode: \(error)")
        }
    }
    
}
