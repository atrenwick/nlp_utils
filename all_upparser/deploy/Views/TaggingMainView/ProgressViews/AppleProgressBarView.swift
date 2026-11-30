//
//  ProgressBars.swift
//  Tagger
//
//  Created by Adam on 31/08/2026.
//

import Foundation
import SwiftUI

struct AppleProgressBarView: View {
    @Environment(AppModel.self) internal var model
    @Binding var myConfig: TaggerConfig
    var requestNum: Int = 0
    var total: Double { Double(myConfig.progressConfig.totalCount)}
    var processed: Double { Double(myConfig.progressConfig.processedCount)}
    var clampedValue: Double { total > 0 ? max(0, min(processed, total)) : 0}

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(myConfig.safePercent )% completed")
                Spacer()
                Text(myConfig.speedInfo.rate)
            }
            .font(.callout)
            .foregroundColor(.primary)
        
            ProgressView(value: clampedValue, total: total)
            HStack {
                Text("\(processed.f0String()) of \(clampedValue.f0String())")
                Spacer()
                Text(myConfig.speedInfo.eta)
            }
            .font(.footnote)
            .foregroundColor(.secondary)
        }
    }
}
