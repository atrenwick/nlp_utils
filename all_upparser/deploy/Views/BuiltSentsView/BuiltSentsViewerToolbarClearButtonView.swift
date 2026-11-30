//
//  BuiltSentsViewerToolbarClearButtonView.swift
//  Tagger
//
//  Created by Adam on 30/11/2026.
//
import SwiftUI

struct BuiltSentsViewerToolbarClearButtonView: View {
    @Binding var showClearAllButton: Bool
    var body: some View{
        Button{
            showClearAllButton = true
        } label: {
            Text("Clear all")
        }
    }
}

