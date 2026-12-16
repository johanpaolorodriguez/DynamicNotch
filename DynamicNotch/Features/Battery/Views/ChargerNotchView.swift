//
//  ChargerNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

/// Compact charging alert: a bolt on the left, the level on the right.
struct ChargerNotchView: NotchCompactView {
    @ObservedObject var powerService: PowerService

    private var tint: Color {
        BatteryTint.color(level: powerService.batteryLevel, isLowPowerMode: powerService.isLowPowerMode)
    }

    var compactLeading: some View {
        Image(systemName: "bolt.fill")
            .font(.system(size: LiveActivityLayout.earGlyphSize, weight: .semibold))
            .foregroundStyle(tint)
    }

    var compactTrailing: some View {
        Text(verbatim: "\(powerService.batteryLevel)%")
            .foregroundStyle(tint)
    }
}
