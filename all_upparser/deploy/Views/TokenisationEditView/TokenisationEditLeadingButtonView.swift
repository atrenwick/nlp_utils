//
//  TokenisationEditLeadingButtonView.swift
//  Tagger
//
//  Created by Adam on 02/12/2026.
//

import SwiftUI

struct TokenisationEditLeadingButtonView: View {
    @Environment(AppModel.self) private var model
    @Binding var token: TempToken
    var body: some View {
        Button{
            model.insertTempToken( model.myConfig.parsingConfig.insertNewTokPosition, relativeTo: token.id)
        } label: {
                Image(systemName: model.myConfig.parsingConfig.insertNewTokPosition.imageName)
        }
    }
}

