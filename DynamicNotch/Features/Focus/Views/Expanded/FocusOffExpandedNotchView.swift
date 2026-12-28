//
//  FocusOffExpandedNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 8/13/26.
//

internal import AppKit
import SwiftUI

struct FocusOffExpandedNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    let focusModeType: FocusModeType
    
    @ObservedObject private var manager: DoNotDisturbManager
    @Environment(\.locale) private var locale

    init(
        focusModeType: FocusModeType,
        manager: DoNotDisturbManager = .shared
    ) {
        self.focusModeType = focusModeType
        self._manager = ObservedObject(wrappedValue: manager)
    }

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: titleText,
            value: locale.dn("notch.focus.off", fallback: "Off"),
            valueColor: LiveActivityCardStyle.secondary,
            detail: locale.dn("notch.focus.off.subtitle", fallback: "Notifications on")
        ) {
            LiveActivityGlyph(systemName: focusModeType.icon, tint: LiveActivityCardStyle.secondary)
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: focusModeType.icon, tint: LiveActivityColor.secondary)
        } trailingEar: {
            Text(locale.dn("notch.focus.off", fallback: "Off"))
                .foregroundStyle(LiveActivityColor.secondary)
        } content: {
            LiveActivityTitleStack(
                title: titleText,
                subtitle: locale.dn("notch.focus.off.subtitle", fallback: "Notifications on")
            )
        }
    }

    private var activeFocusModeType: FocusModeType {
        if manager.isDoNotDisturbActive {
            return FocusModeType.resolve(
                identifier: manager.currentFocusModeIdentifier,
                name: manager.currentFocusModeName
            )
        }
        return focusModeType
    }
    
    private var titleText: String {
        focusModeType.displayName(locale: locale)
    }
}
