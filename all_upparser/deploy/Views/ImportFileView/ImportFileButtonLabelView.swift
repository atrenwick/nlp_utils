//
//  ImportButtonLabelView.swift
//  Tagger
//
//  Created by Adam on 29/11/2026.
//
import SwiftUI

struct ImportFileButtonLabelView: View{
    @Environment(AppModel.self) internal var model

    var body: some View{
        if model.fileContainerModel.localSandboxFileURL == nil {
            Text("Select Input File")
        } else {
            Image(systemName: "arrow.triangle.2.circlepath")
        }
    }
}
