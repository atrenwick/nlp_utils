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
struct TaggingMainView: View {
    @Environment(AppModel.self) internal var model

    @AppStorage("buttonColor1Default") var buttonColor1DefaultData = Data()
    @AppStorage("buttonColor2Default") var buttonColor2DefaultData = Data()
    @State var buttonColor1: Color = .yellow
    @State var buttonColor2: Color = .orange
    
    @State internal var isLoading = false
    @State internal var loadedCount = 1
    @State internal var loadStatus = ""
    @State internal var taggingInProgress: Bool = false
    @State var isFirstRun: Bool = true
    @State var currentStatus: String = ""
    @State var currentPipelineLoaded: Bool = false
    @State var currentPipelineDesc: PipelineDesc?
    @State var showInterruptButton: Bool = false
    @State var interruptSignalled: Bool = false
    @State var loadedPipelines: [PipelineHelper] = [ ]

#if DEBUG
    let runfive = false //
#endif

    var body: some View {
        @Bindable var model = model

        NavigationStack{
            Form {
                TaggingMainInputTypeView()
                    .accessibilityIdentifier("InputTypePicker")
                
                // First Picker
                Section("Parameters"){
                    InputFileSectionView()
                    MatchDetectToggleView()
                    ArchitecturePickerView()
                    ConstrainedPickerForLangView()
                    ConstrainedPickerForTBView()
                    NavigationLink("Select processor steps"){ ProcessorStepConfigViewSection() }
                    NavigationLink("Define offsets"){ TaggingOffsetParamsView() }
                }
                
                NavigationLink(destination:
                                MultiParseConfigurationView()){
                    HStack{
                        Text("Multiparses")
                        Spacer()
                        Image(systemName: "\(model.myConfig.parsingConfig.pipelineRequests.count).circle.fill" )
                    }.foregroundStyle( model.currentMode == .multi ? .green : .blue )
                }

                ExportConfigExtractedView()
                //#if debug
                //                RunExplicitButtonExtractedView(myConfig: $myConfig)
                //#endif
                
                // MARK: the Go button
                Section{
                    Group{
                        TaggingMainGoSectionUpperHalfView(
                            currentStatus: $currentStatus,
                            isLoading: $isLoading,
                            loadedCount: $loadedCount,
                            loadStatus: $loadStatus,
                            myConfig: $model.myConfig,
                            isPipelineReady: isPipelineReady,
                            loadTotal: loadTotal,
                            missingReqsMessage: missingReqsMessage,
                        )
                        Button {
                            runTagging(
                                taggingInProgress: $taggingInProgress,
                                isFirstRun: $isFirstRun,
                            )
                        } label: {
                            TaggingMainViewProgressButtonView(
                                taggingInProgress: taggingInProgress,
                                currentPipelineDesc: $currentPipelineDesc,
                                currentPipelineLoaded: $currentPipelineLoaded
                            )
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(bigButtonColor)
                        .clipShape(Capsule())
                        .controlSize(.large)
                        .disabled(taggingInProgress || !isPipelineReady)
                        .padding()
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if taggingInProgress || 1 == 1 {
                            Button("Stop") {
                                showInterruptButton = true
                            }
                            .tint(.red)
                        }
                    }
                    .confirmationDialog(
                        "Interrupt",
                        isPresented: $showInterruptButton,
                        titleVisibility: .visible
                    ){
                        Button("Stop", role: .destructive){
                            interruptSignalled = true
                            model.myConfig.progressConfig.processingStatus = .interrupted
                        }
                        Button("Cancel", role: .cancel){ }
                    } message: {
                        Text("Items processed so far will be kept")
                    }
                    .alert("Error !",
                           isPresented: Binding(
                            get: {model.myConfig.progressConfig.alertMessage != nil},
                            set: {if !$0 {model.myConfig.progressConfig.alertMessage = nil} } )
                    ) { Button("OK", role: .cancel) { }
                    } message: { Text(model.myConfig.progressConfig.alertMessage ?? "") }
                }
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
        }
        .onAppear(perform: loadButtonColours)
    }
}

#Preview {
    TaggingMainView().environment(AppModel())
}


