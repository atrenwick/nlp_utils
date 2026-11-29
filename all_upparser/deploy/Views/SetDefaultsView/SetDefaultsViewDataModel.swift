//
//  DefaultColorHelper.swift
//  Tagger
//
//  Created by Adam on 29/11/2026.
//
import SwiftUI

protocol DefaultColorHelper {
    
    var buttonColor1DefaultDataBinding: Binding<Data> { get }
    var buttonColor2DefaultDataBinding: Binding<Data> { get }
}
extension DefaultColorHelper {
    /// default colors -> descriptions for ForEach iteration
    var defaultColors: [DefaultColorDescription] { [
        DefaultColorDescription(
            dcLabel: label(buttonColor1DefaultDataBinding.wrappedValue, "fallbackNameForView"),
            dcSelection: buttonColor1DefaultDataBinding,
            dcName: "fallback1",
            dcFallback: Color.yellow
        ),
        DefaultColorDescription(
            dcLabel: label(buttonColor2DefaultDataBinding.wrappedValue, "fallbackNameForView"),
            dcSelection: buttonColor2DefaultDataBinding,
            dcName: "fallback2",
            dcFallback: Color.green)
    ]
    }

    /// helper functions for protocol
    func color(_ data: Binding<Data>, name: String, fallback: Color) -> Binding<Color> {
        Binding(
            get: { stored(data.wrappedValue)?.color ?? fallback },
            set: { newColor in
                let keptName = stored(data.wrappedValue)?.name  ?? name
                data.wrappedValue = (try? JSONEncoder().encode(StoredColor(newColor, name: keptName)))
                ?? data.wrappedValue
            }
        )
    }
    private func stored(_ data: Data) -> StoredColor? {
        try? JSONDecoder().decode(StoredColor.self, from: data)
    }
    private func label(_ data: Data, _ defaultName: String) -> String {
        stored(data)?.name ?? defaultName
    }
}

extension SetDefaultsConstrainedLangPickerView{
    var availableLanguages: [Language] {
        ConfigurationRules.availableLanguages(for: selectedArchitecture)
        }
    
    func updateSelectedTB(){
        if let first = $selection.wrappedValue.availableTBs.first {
            selectedTreebankDefault = first
        }

    }
}

extension SetDefaultsConstrainedTBPickerView{
    var availableTreebanks: [Language.Treebank] {
        ConfigurationRules.availableTreebanks(for: selectedArchitecture, language: selectedLang as! Language)
            .sorted {$0.shortTidy < $1.shortTidy}
    }
}

extension SetDefaultsPickerView{
    // optional to yield tokenising method if T is Tokenizing method
    var itemToDrop: T? {
        if title.contains("txt tokMethod failover") {
            // Safely attempt to cast .whale to whatever generic type T currently is
            return TokenizingMethod.trained as? T
        }
        return nil
    }

    // 2. Filter the cases using a nil check
    var filteredCases: [T] {
        if let dropItem = itemToDrop {
            // If we have an item to drop, filter it out!
            return T.allCases.filter { $0 != dropItem }
        } else {
            // Otherwise, return all cases normally (or if T is a different enum type)
            return Array(T.allCases)
        }
    }
}

extension SetDefaultsView{
    func updateLemmaSource(onPrimaryPicker: Bool){
        if onPrimaryPicker {
            if secLemSourceDefault == priLemSourceDefault {
                if let remaining = LemmaSource.allCases.filter({ format in format != secLemSourceDefault  }).first{
                    priLemSourceDefault = remaining
                }
            }
        } else {
            if secLemSourceDefault == priLemSourceDefault {
                if let remaining = LemmaSource.allCases.filter({ format in format != priLemSourceDefault  }).first{
                    secLemSourceDefault = remaining
                }
            }
        }
    }
}
