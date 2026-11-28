//
//  BuiltSentsViewer.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

///look at built sentences
struct BuiltSentsViewerView: View {
    @Environment(AppModel.self) private var model
    @State var showClearAllButton: Bool = false
    var body: some View{
        @Bindable var model = model
        Form{
            ForEach($model.builtSents, id:\.self.id) { $sent in
                NavigationLink(destination: TokenisationEditView()) {
                    Text(sent.toShowString(tempToks: sent.tempToks))
                }
                .contentShape(Rectangle())
                .swipeActions(edge: .trailing){
                    Button(role: .destructive){
                        model.builtSents.removeAll(where: {$0.id == sent.id})
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .toolbar{
            if model.builtSents.count > 0 {
                ToolbarItem(placement: .topBarTrailing){
                    Button{
                        showClearAllButton = true
                    } label: {
                        Text("Clear all")
                    }
                }
            }
        }
        .confirmationDialog("Clear all" , isPresented: $showClearAllButton, titleVisibility: .visible){
            Button("Clear all", role: .destructive){
                model.builtSents = []
            }
            Button("Cancel", role: .cancel){ }
        } message: {
            Text("Clear all built sents")
        }
    }
}
