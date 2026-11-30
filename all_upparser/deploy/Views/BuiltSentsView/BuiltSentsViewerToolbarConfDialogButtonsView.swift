//
//  BuiltSentsViewerToolbarConfDialogButtonsView.swift
//  Tagger
//
//  Created by Adam on 30/11/2026.
//


import SwiftUI
struct BuiltSentsViewerToolbarConfDialogButtonsView: View{
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        Button("Clear all", role: .destructive){
            model.builtSents = []
        }
        Button("Cancel", role: .cancel){ }
    }
}
