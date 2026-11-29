//
//  ImportButtonLabelView.swift
//  Tagger
//
//  Created by Adam on 29/11/2026.
//
import SwiftUI

struct ImportFileButtonLabelView: View{
    let fileContainerModel: SourceFileContainerModel

    var body: some View{
        if fileContainerModel.localSandboxFileURL == nil {
            Text("Select Input File")
        } else {
            Image(systemName: "arrow.triangle.2.circlepath")
        }
    }
    
}
