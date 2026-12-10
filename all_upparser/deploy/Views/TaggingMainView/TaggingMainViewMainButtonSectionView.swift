//
//  TaggingMainViewMainButtonSectionView.swift
//  Tagger
//
//  Created by Adam on 03/12/2026.
//

import SwiftUI
struct TaggingMainViewMainButtonSectionView: View{
    @Environment(AppModel.self) internal var model
//    @Environment(MainViewParams.self) internal var mainViewParams

    var body: some View {
        @Bindable var model = model
        Section{
            TaggingMainViewMainButtonBodyView()
                // swipe action
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    if model.mainViewParams.taggingInProgress || 1 == 1 {
                        Button("Stop") {
                            model.mainViewParams.showInterruptButton = true
                        }
                        .tint(.red)
                    }
                }

                // confirmation dialog
                .confirmationDialog(
                    "Interrupt",
                    isPresented: Bindable(model.mainViewParams).showInterruptButton,
                    titleVisibility: .visible
                ){
                    Button("Stop", role: .destructive){
                        model.mainViewParams.interruptSignalled = true
                        model.myConfig.progressConfig.processingStatus = .interrupted
                    }
                    Button("Cancel", role: .cancel){ }
                } message: {
                    Text("Items processed so far will be kept")
                }

                // alert
                .alert("Error !",
                       isPresented: Binding(
                        get: {model.myConfig.progressConfig.alertMessage != nil},
                        set: {if !$0 {model.myConfig.progressConfig.alertMessage = nil} } )
                ) { Button("OK", role: .cancel) { }
                } message: { Text(model.myConfig.progressConfig.alertMessage ?? "") }
        }
    }
}
