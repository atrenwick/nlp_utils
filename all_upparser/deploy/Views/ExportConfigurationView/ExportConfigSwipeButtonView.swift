//
//  ExportConfigSwipeButtonView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

struct ExportConfigSwipeButtonView: View & ExportHelper {
    @Environment(AppModel.self) internal var model
    @State var hasAppeared: Bool = true //for protocol conformance
    @State var fileToView: URL? //for protocol conformance
    @State var alertMessage: String? //for protocol conformance

    let generator: UIImpactFeedbackGenerator
    var body: some View {
        HStack{
            ForEach(ExportConfigSwipeButtonItem.allButtons){button in
                Button(role: .confirm){
                    setOutputDirTo(button.outputDir)
                    generator.impactOccurred()
                } label: {
                    VStack{
                        Text(button.text)
                            .foregroundStyle(.primary)
                        Image(systemName: button.imageName)
                    }
                    .tint(button.color)
                }
            }
        }
    }
}
