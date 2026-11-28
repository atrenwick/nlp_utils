//
//  TokenisationEditView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

/// View to edit tokenisation with form
struct TokenisationEditView: View {
    @Environment(AppModel.self) private var model
    @FocusState var isFocused
    
    var body: some View {
        @Bindable var model = model
        Form{
            ForEach($model.toks) { token in
                HStack{
                    TextField("Token", text: token.form)
                }
                .contentShape(Rectangle())
                .swipeActions(edge: .trailing){
                    Button(role: .destructive){
                        model.toks.removeAll(where: {$0.id == token.id})
                    } label : {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading){
                    Button{
                        insertItem( model.myConfig.parsingConfig.insertNewTokPosition, relativeTo: token.id)
                    } label: {
                            Image(systemName: model.myConfig.parsingConfig.insertNewTokPosition.imageName)
                    }
                }
                .textInputAutocapitalization(TextInputAutocapitalization.never)
                .autocorrectionDisabled()
                .focused($isFocused)
                .submitLabel(.go)
                .onSubmit {
                    isFocused = false
                }
            }
        }
    }
}

extension TokenisationEditView{
    
    func insertItem(_ position: InsertPosition, relativeTo id: UUID){
        @Bindable var model = model
        guard let index = model.toks.firstIndex(where: { $0.id == id }) else { return }
        let newItem = TempToken(form: "")
        let insertionIndex = (position == .before) ? index : index + 1
        model.toks.insert(newItem, at: insertionIndex)
    }
    
}
