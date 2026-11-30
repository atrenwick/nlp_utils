//
//  BuiltSentsViewer.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI
struct BuiltSentHolder: Identifiable, Hashable{
    var id = UUID()
    var tempToks: [TempToken]
    
}
///look at built sentences
struct BuiltSentsViewerView: View {
    @Environment(AppModel.self) private var model
    @State var showClearAllButton: Bool = false

    var body: some View{
        @Bindable var model = model
        Form{
            ForEach($model.builtSents, id:\.self.id) { $sent in
                NavigationLink(destination: TokenisationEditView()) {
                    Text(sent.tempToks.toShowString())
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
                    BuiltSentsViewerToolbarClearButtonView(showClearAllButton: $showClearAllButton)
                }
            }
        }
        .confirmationDialog("Clear all" , isPresented: $showClearAllButton, titleVisibility: .visible){
            BuiltSentsViewerToolbarConfDialogButtonsView()
        } message: {
            Text("Clear all built sents")
        }
    }
}

