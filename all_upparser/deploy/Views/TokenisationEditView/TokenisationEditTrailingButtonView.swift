//
//  TokenisarionEditTrailingButtonView.swift
//  Tagger
//
//  Created by Adam on 02/12/2026.
//
import SwiftUI

struct TokenisationEditTrailingButtonView: View {
    @Environment(AppModel.self) internal var model
    @Binding var token: TempToken
    
    var body: some View {
        
        Button(role: .destructive){
            model.toks.removeAll(where: {$0.id == token.id})
        } label : {
            Label("Delete", systemImage: "trash")
        }
    }
}
