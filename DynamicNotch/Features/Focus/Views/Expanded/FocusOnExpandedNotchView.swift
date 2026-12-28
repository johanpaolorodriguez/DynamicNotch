//
//  FocusOnExpandedNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 8/13/26.
//

internal import AppKit
import SwiftUI

struct FocusOnExpandedNotchView: View {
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
            value: locale.dn("notch.focus.on", fallback: "On."),
            valueColor: activeFocusModeType.tint,
            detail: locale.dn("notch.focus.on.subtitle", fallback: "Notifications silenced")
        ) {
            LiveActivityGlyph(systemName: activeFocusModeType.icon, tint: activeFocusModeType.tint)
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: activeFocusModeType.icon, tint: activeFocusModeType.tint)
        } trailingEar: {
            Text(locale.dn("notch.focus.on", fallback: "On."))
                .foregroundStyle(activeFocusModeType.tint)
        } content: {
            LiveActivityTitleStack(
                title: titleText,
                subtitle: locale.dn("notch.focus.on.subtitle", fallback: "Notifications silenced")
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
        let modeName = manager.currentFocusModeName
        if !modeName.isEmpty {
            return modeName
        }
        return activeFocusModeType.displayName(locale: locale)
    }
}
