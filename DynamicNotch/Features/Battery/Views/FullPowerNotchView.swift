//
//  FullPowerNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

struct FullPowerNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale
    @ObservedObject var powerService: PowerService

    let style: BatteryNotificationStyle

    var body: some View {
        Group {
            if style == .compact {
                BatteryCompactStatusView(
                    title: locale.dn("notch.battery.full", fallback: "Full Battery"),
                    batteryLevel: powerService.batteryLevel,
                    tint: batteryColor
                )
            } else if isNotchless {
                card
            } else {
                detailStyle
            }
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: locale.dn("notch.battery.detail.fullTitle", fallback: "Full Battery"),
            value: "\(powerService.batteryLevel)%",
            valueColor: batteryColor
        ) {
            LiveActivityGlyph(systemName: "battery.100", tint: batteryColor, size: 13)
        } content: {
            LiveActivityCardBar(
                progress: Double(powerService.batteryLevel) / 100,
                tint: batteryColor,
                label: locale.dn("notch.battery.detail.fullyCharged", fallback: "Your Mac is fully charged."),
                note: ""
            )
        }
    }

    /// The detail style on the shared frame: a full-battery glyph in the left ear, the level in the
    /// right ear, the title and status line, and the level bar. No controls.
    private var detailStyle: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: "battery.100", tint: batteryColor)
        } trailingEar: {
            Text(verbatim: "\(powerService.batteryLevel)%")
                .foregroundStyle(batteryColor)
        } content: {
            VStack(alignment: .leading, spacing: 8) {
                LiveActivityTitleStack(
                    title: locale.dn("notch.battery.detail.fullTitle", fallback: "Full Battery"),
                    subtitle: locale.dn("notch.battery.detail.fullyCharged", fallback: "Your Mac is fully charged.")
                )
                LiveActivityProgressBar(
                    progress: Double(max(0, min(100, powerService.batteryLevel))) / 100,
                    tint: batteryColor
                )
            }
        }
    }

    private var batteryColor: Color {
        powerService.isLowPowerMode ? .yellow : .green
    }
}
