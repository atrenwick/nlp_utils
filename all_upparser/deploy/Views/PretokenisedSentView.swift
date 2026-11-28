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
            .onDelete(perform: removeItems)
        }
    }
    
}

extension PretokenisedSentView{
    private func removeItems(_ offsets: IndexSet) {
        @Bindable var model = model
        guard !offsets.isEmpty else { return }
        // 2. Filter the offsets to ensure they are actually within the current bounds.
        let validOffsets = IndexSet(offsets.filter { $0 < model.pretokSentsOut.count })
        // If no offsets are valid (e.g., the user swiped on a deleted cell), just bail.
        guard !validOffsets.isEmpty else { return }
        model.pretokSentsOut.remove(atOffsets: offsets)
    }
}
