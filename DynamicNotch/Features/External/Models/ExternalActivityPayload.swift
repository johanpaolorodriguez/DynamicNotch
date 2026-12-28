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
    /// SF Symbol name for the leading ear (bare, in `tint`).
    var icon: String = ""
    /// An app (bundle id, name or path) whose icon is the leading ear, bare, in place of `icon`. Also takes
    /// the path of an image file, drawn as it is (an agent's mark).
    var app: String = ""
    var tint: Color = .white
    /// 0...1: a ring in the compact side and bubble, and a bar in the body when there are no `items`.
    var progress: Double?
    /// Live activity priority, clamped to the app's configurable range.
    var priority: Int = NotchContentPriority.default + 1
    /// Alert duration in seconds. `inf` keeps an alert until it is clicked or swiped away.
    var duration: TimeInterval = 3
    /// Opened on click: a URL (https://, t3code://, ...), a file or folder path, or an app
    /// (bundle id or name), which is brought forward.
    var open: String = ""
    /// Shell command run on click (zsh -lc). Only taken from distributed notifications, never from
    /// dynamicnotch:// URLs, which any web page can link to.
    var run: String = ""
    /// Text for the compact trailing side in place of `value` (sent as `compact`), e.g. "Done" or "3/6",
    /// while `value` stays in the expanded ear. Empty: the compact side shows `value`, or a progress ring
    /// when `progress` is set.
    var compactValue: String = ""
    /// Label of the one filled capsule in the expanded body, e.g. Retry or Pin. Shown only with
    /// `buttonOpen` or `buttonRun` set; the capsule runs its action and leaves the click to `open`.
    var button: String = ""
    /// What the capsule opens (sent as `buttonOpen`), same forms as `open`.
    var buttonOpen: String = ""
    /// Shell command the capsule runs (sent as `buttonRun`). Like `run`, only from distributed notifications.
    var buttonRun: String = ""
    /// Subagents (or any sub-tasks) of the activity, one segment each, in start order. While set, the
    /// right ear shows one dot per sub-task (the newest four) and the running count, and `value` moves
    /// into the body. Sent as `running|running|done|failed`.
    var satellites: [Satellite] = []
    /// Rows listed in the body when expanded. Sent as a JSON array of
    /// `{"title", "detail", "status", "since", "until" (epoch seconds), "kind"}`. Running rows show
    /// their elapsed time; finished rows fold into one row unless `satellites` is set (the dots count them).
    var items: [Item] = []
    /// Label above `items` in the old list layout. Still parsed; the body no longer draws it.
    var header: String = ""

    nonisolated enum Satellite: String, Equatable {
        case running, done, failed

        /// Also takes the status names T3 Code and Claude Code use.
        init?(name: String) {
            switch name.trimmingCharacters(in: .whitespaces).lowercased() {
            case "running", "active", "busy", "pending": self = .running
            case "done", "completed", "complete", "idle", "ok", "success": self = .done
            case "failed", "failure", "error", "interrupted", "cancelled", "canceled": self = .failed
            default: return nil
            }
        }

        var color: Color {
            switch self {
            case .running: return Color(red: 0.353, green: 0.663, blue: 1)    // #5AA9FF
            case .done: return Color(red: 0.188, green: 0.820, blue: 0.345)   // #30D158
            case .failed: return Color(red: 1, green: 0.271, blue: 0.227)     // #FF453A
            }
        }
    }

    struct Item: Equatable, Identifiable {
        let id: Int
        var title: String
        var detail: String = ""
        var status: Satellite = .running
        var since: Date?
        /// When it finished; a finished row shows `until - since`.
        var until: Date?
        /// Parsed for senders that send it, not drawn.
        var kind: String = ""
    }

    var runningCount: Int { satellites.filter { $0 == .running }.count }

    var hasClickAction: Bool { !open.isEmpty || !run.isEmpty }

    /// The capsule shows only when it has a label and something to do.
    var hasButton: Bool { !button.isEmpty && (!buttonOpen.isEmpty || !buttonRun.isEmpty) }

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
        compactValue = fields["compact"] ?? ""
        button = fields["button"]?.trimmingCharacters(in: .whitespaces) ?? ""
        buttonOpen = fields["buttonOpen"]?.trimmingCharacters(in: .whitespaces) ?? ""
        if allowsRun { buttonRun = fields["buttonRun"] ?? "" }
        satellites = (fields["satellites"] ?? "")
            .split(separator: "|")
            .compactMap { Satellite(name: String($0)) }
        items = Self.items(fromJSON: fields["items"] ?? "")
        header = fields["header"]?.trimmingCharacters(in: .whitespaces) ?? ""
    }

    /// Rows from a JSON array of objects; entries without a title are skipped.
    static func items(fromJSON json: String) -> [Item] {
        guard !json.isEmpty,
              let data = json.data(using: .utf8),
              let array = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return [] }
        return array.enumerated().compactMap { index, object in
            guard let title = object["title"] as? String, !title.isEmpty else { return nil }
            var item = Item(id: index, title: title)
            item.detail = object["detail"] as? String ?? ""
            item.status = (object["status"] as? String).flatMap(Satellite.init(name:)) ?? .running
            item.since = (object["since"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) }
            item.until = (object["until"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) }
            item.kind = object["kind"] as? String ?? ""
            return item
        }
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
