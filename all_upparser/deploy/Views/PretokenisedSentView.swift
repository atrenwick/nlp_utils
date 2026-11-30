//
//  PretokenisedSentView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

/// View for looking at pretokenized sentences
struct PretokenisedSentView : View {
    @Environment(AppModel.self) private var model
    var body: some View{
        ScrollView{
            ForEach(model.pretokSentsOut, id:\.self){instance in
                Text("foo")
                ForEach(instance.tokens, id:\.self){tok in
                Text(tok)}
            }
            .onDelete(perform: model.removePretokSent)
        }
    }
}
