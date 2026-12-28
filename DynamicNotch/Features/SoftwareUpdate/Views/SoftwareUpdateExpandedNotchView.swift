//
//  SoftwareUpdateExpandedNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 10/21/26.
//

import SwiftUI

struct SoftwareUpdateExpandedNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale
    @ObservedObject private var updater = SparkleUpdater.shared

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: "DynamicNotch",
            value: updater.latestVersionString,
            valueColor: SoftwareUpdateMark.tint,
            detail: locale.dnFormat("notch.softwareUpdate.installed", fallback: "Installed %@", installedVersion)
        ) {
            LiveActivityGlyph(systemName: SoftwareUpdateMark.symbol, tint: LiveActivityCardStyle.text)
        } control: {
            Button(locale.dn("notch.softwareUpdate.install", fallback: "Install")) {
                updater.openDownloadPage()
            }
            .buttonStyle(LiveActivityCardPillStyle())
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            mark
        } content: {
            HStack(alignment: .center, spacing: 12) {
                description
                Spacer(minLength: 8)
                installButton
            }
        }
    }

    private var installedVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// The bare mark, no container: HIG asks for a logo mark, not the whole app icon.
    private var mark: some View {
        LiveActivityGlyph(systemName: SoftwareUpdateMark.symbol, tint: LiveActivityColor.primary, size: 20)
    }

    private var description: some View {
        LiveActivityTitleStack(
            title: locale.dn("notch.softwareUpdate.available", fallback: "Update Available"),
            subtitle: locale.dnFormat("notch.softwareUpdate.version", fallback: "Version %@", updater.latestVersionString)
        )
    }

    /// The one control: a filled capsule, as Apple's AirDrop alert uses.
    private var installButton: some View {
        Button(action: {
            updater.openDownloadPage()
        }) {
            Text(locale.dn("notch.softwareUpdate.install", fallback: "Install"))
        }
        .buttonStyle(LiveActivityCapsuleButtonStyle(tint: SoftwareUpdateMark.tint))
    }
}

/// The update activity's mark and tint, shared by the ears, the body and the bubble.
enum SoftwareUpdateMark {
    static let symbol = "face.smiling"
    static let tint = Color.blue
}
