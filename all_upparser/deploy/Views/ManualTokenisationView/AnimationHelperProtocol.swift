//
//  AnimationHelper.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//
import SwiftUI

protocol AnimationHelper{
    var succeeded: Bool {get nonmutating set }
    var bounceCount: Int {get nonmutating set }
}

extension AnimationHelper{
    func flashSuccess() {
        withAnimation(.spring(duration: 0.3)) { succeeded = true }
        bounceCount += 1
    }
}
