//
//  DefaultColorPickerView.swift
//  Tagger
//
//  Created by Adam on 05/11/2026.
//

import SwiftUI

// Pickers to set default colours for Pipeline currently cached/not cached, save to @AppStorage
struct SetDefaultsColorPickerView: View, DefaultColorHelper {
    @AppStorage("buttonColor1Default") var buttonColor1DefaultData: Data = (try? JSONEncoder().encode(StoredColor(.green, name: "Button Color: Use cached pipe"))) ?? Data()
    @AppStorage("buttonColor2Default") var buttonColor2DefaultData: Data = (try? JSONEncoder().encode(StoredColor(.blue, name: "Button Color: Load new"))) ?? Data()

    // bindings for protocol compliance
    var buttonColor1DefaultDataBinding: Binding<Data> { $buttonColor1DefaultData }
    var buttonColor2DefaultDataBinding: Binding<Data> { $buttonColor2DefaultData }
    
    var body: some View {
        
        ForEach(defaultColors, id:\.self.id){defColor in
            ColorPicker(
                defColor.dcLabel,
                selection: color(
                    defColor.dcSelection,
                    name: defColor.dcName,
                    fallback: defColor.dcFallback
                )
            )
        }
    }
}

#Preview {
    SetDefaultsColorPickerView()
}

