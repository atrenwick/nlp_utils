//
//  RunOutputDetailMakeDictSectionView.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI

struct RunOutputDetailMakeDictSectionView : View {
    @Environment(AppModel.self) internal var model
    let run: RunOutput
    @Binding var savedURL: URL?
    var body: some View{
        Section("Dictionary"){
            HStack{
                Text("Make dict")
                Spacer()
                Button {
                    do {
                        savedURL = try model.runXMLWriter(run: run)
                    } catch {
                        error
                        print("Error caught @ 180")
                    }
                } label : {
                    Text("ExportConsolidated")
                }
            }.buttonStyle(.borderedProminent)
        }
    }
}
