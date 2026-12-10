//
//  ExternalActivityPayload.swift
//  DynamicNotch
//
//  Content sent in by other apps and scripts: a live activity that stays until ended, or a
//  temporary alert. Arrives as a URL (dynamicnotch://activity?...) or a distributed notification
//  whose userInfo holds the same keys.
//

import SwiftUI

struct ExternalActivityPayload: Equatable {
    enum Action: String {
        /// Start or update a live activity.
        case activity
        /// Show a temporary alert for `duration` seconds.
        case alert
        /// End the live activity with this id.
        case end
    }

    static let idPrefix = "external."

    let action: Action
    /// Caller's id; the same id updates in place.
    let id: String
    var title: String = ""
    var value: String = ""
    var detail: String = ""
    /// SF Symbol name shown before the title.
    var icon: String = ""
    /// An app (bundle id, name or path) whose icon is shown before the title, in place of `icon`.
    var app: String = ""
    var tint: Color = .white
    /// 0...1; drawn as a ring (compact) and a bar (expanded) when set.
    var progress: Double?
    /// Live activity priority, clamped to the app's configurable range.
    var priority: Int = NotchContentPriority.default + 1
    /// Alert duration in seconds.
    var duration: TimeInterval = 3
    /// Opened on click: a URL (https://, t3code://, ...), a file or folder path, or an app
    /// (bundle id or name), which is brought forward.
    var open: String = ""
    /// Shell command run on click (zsh -lc). Only taken from distributed notifications, never from
    /// dynamicnotch:// URLs, which any web page can link to.
    var run: String = ""

    var hasClickAction: Bool { !open.isEmpty || !run.isEmpty }

    var contentID: String { Self.idPrefix + id }

    /// Reads `action` (default `activity`), `id` (required) and the optional fields from string pairs.
    init?(fields: [String: String], action defaultAction: Action? = nil, allowsRun: Bool = false) {
        let action = fields["action"].flatMap(Action.init(rawValue:)) ?? defaultAction ?? .activity
        guard let id = fields["id"]?.trimmingCharacters(in: .whitespaces), !id.isEmpty else { return nil }
        self.action = action
        self.id = id
        title = fields["title"] ?? ""
        value = fields["value"] ?? ""
        detail = fields["detail"] ?? ""
        icon = fields["icon"] ?? ""
        app = fields["app"] ?? ""
        if let tint = fields["tint"] { self.tint = Self.color(tint) }
        if let progress = fields["progress"].flatMap(Double.init) { self.progress = min(max(progress, 0), 1) }
        if let priority = fields["priority"].flatMap(Int.init) { self.priority = NotchContentPriority.clamped(priority) }
        if let duration = fields["duration"].flatMap(Double.init), duration > 0 { self.duration = duration }
        open = fields["open"]?.trimmingCharacters(in: .whitespaces) ?? ""
        if allowsRun { run = fields["run"] ?? "" }
    }

    /// dynamicnotch://activity?id=...  (the host is the action)
    init?(url: URL) {
        guard url.scheme?.lowercased() == "dynamicnotch",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        var fields: [String: String] = [:]
        for item in components.queryItems ?? [] {
            fields[item.name] = item.value ?? ""
        }
        self.init(fields: fields, action: url.host.flatMap(Action.init(rawValue:)))
    }

    /// A color name (red, orange, yellow, green, mint, teal, cyan, blue, indigo, purple, pink, white, gray)
    /// or hex: #RRGGBB, RRGGBB or 0xAARRGGBB.
    static func color(_ value: String) -> Color {
        switch value.lowercased() {
        case "red": return .red
        case "orange": return .orange
        case "yellow": return .yellow
        case "green": return .green
        case "mint": return .mint
        case "teal": return .teal
        case "cyan": return .cyan
        case "blue": return .blue
        case "indigo": return .indigo
        case "purple": return .purple
        case "pink": return .pink
        case "gray", "grey": return .gray
        case "white", "": return .white
        default:
            var hex = value.lowercased().replacingOccurrences(of: "#", with: "")
            if hex.hasPrefix("0x") { hex.removeFirst(2) }
            if hex.count == 8 { hex.removeFirst(2) }
            guard hex.count == 6, let rgb = UInt32(hex, radix: 16) else { return .white }
            return Color(
                red: Double(rgb >> 16 & 0xff) / 255,
                green: Double(rgb >> 8 & 0xff) / 255,
                blue: Double(rgb & 0xff) / 255
            )
        }
    }
}
