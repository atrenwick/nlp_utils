//
//  TaggingMainView.swift
//  Tagger
//
//  Created by Adam on 08/09/2026.
//

import SwiftUI
internal import UniformTypeIdentifiers
import Combine

typealias PipelineKey = String
struct TaggingMainView: View, MainTagProcessViewHelper {
    @Environment(AppModel.self) internal var model
//    @State var mainViewParams: MainViewParams = MainViewParams()
    @State var mainViewUIParams: MainViewUIParams = MainViewUIParams()

    var body: some View {
        @Bindable var model = model
        
        NavigationStack{
            Form {
                TaggingMainInputTypeView()
                    .accessibilityIdentifier("InputTypePicker")
                Section("Parameters"){
                    InputFileSectionView()
                    MatchDetectToggleView()
                    ArchitecturePickerView()
                    ConstrainedPickerForLangView()
                    ConstrainedPickerForTBView()
                    NavigationLink("Select processor steps"){ ProcessorStepConfigViewSection() }
                    NavigationLink("Define offsets"){ TaggingOffsetParamsView() }
                }
                
                NavigationLink{
                    MultiParseConfigurationView()
                } label: {
                    TaggingMainViewMultiparseLabelView()
                }
            }
            
            ExportConfigExtractedView()
            
            // MARK: the Go button is in here
            TaggingMainViewMainButtonSectionView()
        }
        .accessibilityIdentifier("RunParsingButton")
        
        // MARK: toolbar :
        .toolbar{
            if model.myConfig.inputData.builtSents.count > 0 {
                ToolbarItem(placement: .topBarTrailing) {
                    ManualTokenisationToolbarButtonView()
                }
            }
        }
//        .environment(mainViewParams)
        .environment(mainViewUIParams)
        .onAppear(perform: loadButtonColours)
    }
}

#Preview {
    TaggingMainView().environment(AppModel())
}
