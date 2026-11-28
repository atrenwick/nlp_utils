//
//  ExportTypePickerView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//

import SwiftUI

struct ExportTypePickerView: View {
    @Environment(AppModel.self) internal var model
    
    var body: some View {
        @Bindable var model = model
        Picker("Export (sub)type", selection: $model.myConfig.exportConfig.selectedExportFormat){
            ForEach(ExportFormat.allCases.sorted {$0.rawValue < $1.rawValue }){ formatOption in
                Text(formatOption.rawValue)
            }
        }
        
    }
}
