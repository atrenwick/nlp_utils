//
//  ExportConfigSwipeButtonItem.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI
/// static data + struct for buttons
struct ExportConfigSwipeButtonItem: Identifiable {
    
    let text: String
    let imageName: String
    let color: Color
    let outputDir: ResetDirOption
    let id = UUID()
    
    static let allButtons: [ExportConfigSwipeButtonItem] = [
        .init(text: "Default", imageName: "house.fill", color: Color.blue, outputDir: ResetDirOption.defaultvalue),
        .init(text: "Sandbox", imageName: "iphone",     color: Color.green, outputDir: ResetDirOption.sandbox),
    ]
}
