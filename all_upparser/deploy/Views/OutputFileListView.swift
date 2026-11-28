//
//  OutputFileListView.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

///list of output files
struct OutputFileListView: View{
     @Environment(AppModel.self) private var model

    var body: some View{
        Form{
            ForEach(model.runOutputFileList){listItem in
                NavigationLink(destination: FileViewerView(fileURL: listItem.url)) {
                    Text("Output : \(listItem.url.lastPathComponent)")
                }
            }
        }
    }
}
