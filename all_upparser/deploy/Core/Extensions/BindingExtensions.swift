//
//  BindingExtensions.swift
//  Tagger
//
//  Created by Adam on 10/12/2026.
//

import SwiftUI

extension Binding where Value == String? {
    func stringBinding() -> Binding<String> {
        Binding<String>(
            get: { self.wrappedValue ?? "" },
            set: { newValue in
                self.wrappedValue = newValue.isEmpty ? nil : newValue
            }
        )
    }
}

extension Binding where Value == Int? {
    func intBinding() -> Binding<Int> {
        Binding<Int>(
            get: { self.wrappedValue ?? 0 },
            set: { newValue in
                self.wrappedValue = newValue   // always store what was entered
            }
        )
    }
}

