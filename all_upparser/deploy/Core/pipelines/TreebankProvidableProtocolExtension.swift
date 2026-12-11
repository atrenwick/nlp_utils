//
//  that.swift
//  Tagger
//
//  Created by Adam on 11/12/2026.
//

import Foundation


/// 1. Define a protocol that guarantees availableTBs exists
protocol TreebankProvidable {
    associatedtype TreebankType: Hashable
    var availableTBs: [TreebankType] { get }
    var defaultTB: TreebankType { get } //
}

/// 2. Conforming  language enum to it
extension Language: TreebankProvidable {
    typealias TreebankType = Language.Treebank
}
