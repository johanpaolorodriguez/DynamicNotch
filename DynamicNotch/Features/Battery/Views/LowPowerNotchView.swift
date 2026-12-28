//
//  LowPowerNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

struct LowPowerNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale
    @ObservedObject var powerService: PowerService

    let style: BatteryNotificationStyle

    var body: some View {
        Group {
            if style == .compact {
                BatteryCompactStatusView(
                    title: locale.dn("notch.battery.low", fallback: "Low Battery"),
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
            title: locale.dn("notch.battery.detail.lowTitle", fallback: "Battery Low"),
            value: "\(powerService.batteryLevel)%",
            valueColor: batteryColor
        ) {
            LiveActivityGlyph(systemName: "battery.25", tint: batteryColor, size: 13)
        } content: {
            LiveActivityCardBar(
                progress: Double(powerService.batteryLevel) / 100,
                tint: batteryColor,
                label: statusLine,
                note: ""
            )
        }
    }

    /// The detail style on the shared frame: a battery glyph in the left ear, the level in the right
    /// ear, the title and a status line, and the level bar. No indicator graphic.
    private var detailStyle: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: "battery.25", tint: batteryColor)
        } trailingEar: {
            Text(verbatim: "\(powerService.batteryLevel)%")
                .foregroundStyle(batteryColor)
        } content: {
            VStack(alignment: .leading, spacing: 8) {
                LiveActivityTitleStack(
                    title: locale.dn("notch.battery.detail.lowTitle", fallback: "Battery Low"),
                    subtitle: statusLine
                )
                LiveActivityProgressBar(
                    progress: Double(max(0, min(100, powerService.batteryLevel))) / 100,
                    tint: batteryColor
                )
            }
        }
    }

    /// "24m left" while macOS estimates it, else the Low Power Mode status.
    private var statusLine: String {
        if let remaining = formattedTimeRemaining {
            return remaining
        }
        if powerService.isLowPowerMode {
            return locale.dn("notch.battery.detail.lowPowerModeEnabled", fallback: "Low Power Mode enabled")
        }
        return locale.dn("notch.battery.detail.turnOnLowPower", fallback: "Turn on Low Power Mode or it is recommended to charge it.")
            .replacingOccurrences(of: "\n", with: " ")
    }

    /// "1h 05m left" / "24m left", from macOS's estimate; nil while it is still calculating.
    private var formattedTimeRemaining: String? {
        guard let seconds = powerService.timeRemaining else { return nil }
        let minutes = Int(seconds / 60)
        let text = minutes >= 60 ? String(format: "%dh %02dm", minutes / 60, minutes % 60) : "\(minutes)m"
        return locale.dnFormat("notch.battery.detail.timeLeft", fallback: "%@ left", text)
    }

    private var batteryColor: Color {
        powerService.isLowPowerMode ? .yellow : .red
    }
}
