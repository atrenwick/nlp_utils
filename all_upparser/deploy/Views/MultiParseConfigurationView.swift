//
//  MultiParseConfigurationView.swift
//  Tagger
//
//  Created by Adam on 11/11/2026.
//

import SwiftUI

struct MultiParseConfigurationView: View {
    @Environment(AppModel.self) private var model
    
    var body: some View {
        @Bindable var model = model
        NavigationStack{
            Form{
                Toggle("Activate multiparse mode", isOn: $model.isMultiMode)
                Section{
                    ArchitecturePickerView()
                    ConstrainedPickerForLangView()
                    ConstrainedPickerForTBView()
                    HStack{
                        Spacer()
                        Button{
                            model.myConfig.addCurrentConfig()
                        } label: {
                            Text("Add")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                Section{
                    ForEach(model.myConfig.parsingConfig.pipelineRequests){item in
                        Text(item.description)
                            .contentShape(Rectangle())
                            .swipeActions(edge: .trailing){
                                Button(role: .destructive){
                                    model.myConfig.parsingConfig.pipelineRequests.removeAll(where: {$0.description == item.description})
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            }.navigationTitle("Multiparse mode")
        }
    }
    
}

#Preview {
//    @Previewable @State var PreviewConfig: TaggerConfig = TaggerConfig()
    MultiParseConfigurationView().environment(AppModel())
}
