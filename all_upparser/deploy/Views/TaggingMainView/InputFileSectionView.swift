//
//  InputFileSectionView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

/// view for choosing input file type
struct InputFileSectionView: View {
    @Environment(AppModel.self) private var model

    var linkDisplayString: String {
        model.builtSents.count > 0 ? "Manual entry:             \(model.builtSents.count) sents" : "Manual entry…"
    }
    var body: some View{
         @Bindable var model = model
        if model.myConfig.inputConfig.inputFileType == .manual {
            Section {
                NavigationLink(linkDisplayString){
                    ManualTokenisationView()
                }
            }
        } else {
            Section{
                ImportFileViewSection(fileContainerModel: model.fileContainerModel, myConfig: $model.myConfig )
            }
        }
    }
}

