//
//  ConstrainedPickerForTB.swift
//  Tagger
//
//  Created by Adam on 27/11/2026.
//
import SwiftUI


/// Customised picker for treebanks based on selected language, with fallbacks, default
struct ConstrainedPickerForTBView: View, CustomPickerHelper{
    @Environment(AppModel.self) var model

    var body: some View{
        @Bindable var model = model

        Picker("Treebank", selection: $model.myConfig.parsingConfig.selectedTreebank){
            ForEach(availableTreebanks.sorted {$0.rawValue < $1.rawValue}, id:\.self){tb in
                Text(tb.shortTidy).tag(tb)
            }
        }
        .onChange(of: model.myConfig.parsingConfig.selectedLanguage) { updateSelectedTB() }
    }
}
