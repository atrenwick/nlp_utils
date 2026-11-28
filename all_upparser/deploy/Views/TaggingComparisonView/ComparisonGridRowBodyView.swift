//
//  ComparisonGridRowBodyView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

struct ComparisonGridRowBodyView: View{
    let selectedGridOption: ComparisonGridOption
    let item: ComparisonElement
    
    
    var body: some View{
        Text(item.tokID)
        Text(item.form)
        Group{
            Text(annotations[0])
            Text(annotations[1])
        }
        .foregroundStyle(annotations[0] == annotations[1] ? .green : .orange )
    }
}

extension ComparisonGridRowBodyView{
    var annotations: [String] {
        switch selectedGridOption {
            case .pos: return [item.pos1, item.pos2]
            case .lemma: return [item.lemma1, item.lemma2]
            case .feats: return [item.feats1, item.feats2]
            case .head: return [item.head1, item.head2]
            case .deprel: return [item.deprel1, item.deprel2]
        }
    }

}
