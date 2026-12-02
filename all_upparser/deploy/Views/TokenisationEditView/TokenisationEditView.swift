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
                    TokenisationEditTrailingButtonView(token: token)
                }
                .swipeActions(edge: .leading){
                    TokenisationEditLeadingButtonView(token: token)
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
