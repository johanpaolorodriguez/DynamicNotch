//
//  BluetoothDetailedNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

/// The detailed AirPods alert on the shared expanded frame: the device glyph in the left ear, the
/// lowest level in the right ear, the name under it, and a ring per part the device reports
/// (left, right, case). With no per-part data, one ring carries the aggregate level.
struct BluetoothDetailedNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) var locale

    @ObservedObject var bluetoothViewModel: BluetoothViewModel
    @ObservedObject var settings: ConnectivitySettingsStore

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: bluetoothViewModel.deviceName,
            value: bluetoothViewModel.lowestBatteryLevel.map { "\(max(0, min(100, $0)))%" }
                ?? locale.dn("notch.bluetooth.connected", fallback: "Connected"),
            valueColor: bluetoothViewModel.lowestBatteryLevel.map(BluetoothBatteryTint.color(for:))
                ?? LiveActivityCardStyle.secondary
        ) {
            LiveActivityGlyph(systemName: bluetoothViewModel.deviceType.sfSymbol, tint: LiveActivityCardStyle.text, size: 15)
        } content: {
            HStack(spacing: LiveActivityCardStyle.tileSpacing) {
                if let parts = bluetoothViewModel.batteryParts, !parts.reported.isEmpty {
                    ForEach(parts.reported) { entry in
                        batteryBar(label: label(for: entry.part), level: entry.level)
                    }
                } else {
                    batteryBar(
                        label: locale.dn("notch.bluetooth.battery", fallback: "Battery"),
                        level: bluetoothViewModel.batteryLevel
                    )
                }
            }
        }
    }

    private func batteryBar(label: String, level: Int?) -> some View {
        LiveActivityCardBar(
            progress: Double(level ?? 0) / 100,
            tint: level.map(BluetoothBatteryTint.color(for:)) ?? .clear,
            label: label,
            value: level == nil ? "---" : nil
        )
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: bluetoothViewModel.deviceType.sfSymbol, tint: LiveActivityColor.primary)
        } trailingEar: {
            earLevel
        } content: {
            HStack(alignment: .center, spacing: 12) {
                LiveActivityTitleStack(
                    title: bluetoothViewModel.deviceName,
                    subtitle: locale.dn("notch.bluetooth.connected", fallback: "Connected")
                )
                Spacer(minLength: 8)
                batteryRings
            }
        }
    }

    @ViewBuilder
    private var earLevel: some View {
        if let level = bluetoothViewModel.lowestBatteryLevel {
            Text(verbatim: "\(max(0, min(100, level)))%")
                .foregroundStyle(BluetoothBatteryTint.color(for: level))
        } else {
            Text(verbatim: "---")
                .foregroundStyle(LiveActivityColor.secondary)
        }
    }

    @ViewBuilder
    private var batteryRings: some View {
        if let parts = bluetoothViewModel.batteryParts, !parts.reported.isEmpty {
            HStack(alignment: .top, spacing: 12) {
                ForEach(parts.reported) { entry in
                    VStack(spacing: 3) {
                        ring(for: entry.level, size: 30, lineWidth: 3)
                        Text(verbatim: label(for: entry.part))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(LiveActivityColor.secondary)
                    }
                }
            }
        } else if let level = bluetoothViewModel.batteryLevel {
            ring(for: level, size: 34, lineWidth: 3.2)
                .overlay {
                    Text(verbatim: "\(max(0, min(100, level)))")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(BluetoothBatteryTint.color(for: level))
                }
        }
    }

    private func ring(for level: Int, size: CGFloat, lineWidth: CGFloat) -> some View {
        let clamped = max(0, min(100, level))
        return LiveActivityRing(
            progress: Double(clamped) / 100,
            tint: BluetoothBatteryTint.color(for: clamped),
            size: size,
            lineWidth: lineWidth
        )
    }

    private func label(for part: BluetoothBatteryParts.Part) -> String {
        switch part {
        case .left:
            return locale.dn("notch.bluetooth.left", fallback: "L")
        case .right:
            return locale.dn("notch.bluetooth.right", fallback: "R")
        case .batteryCase:
            return locale.dn("notch.bluetooth.case", fallback: "Case")
        }
    }
}
