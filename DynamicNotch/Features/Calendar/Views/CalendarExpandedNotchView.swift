import SwiftUI
internal import EventKit
internal import AppKit

/// The next event on the shared frame: the calendar glyph in the left ear, the countdown in the right
/// ear, the title and time and place under it, and one control: a filled Join capsule when the event
/// has a meeting link. Dismiss moves to the context menu.
struct CalendarExpandedNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @ObservedObject var calendarViewModel: CalendarViewModel
    @Environment(\.locale) private var locale

    let notchViewModel: NotchViewModel

    var body: some View {
        if let event = calendarViewModel.nextEvent {
            Group {
                if isNotchless {
                    card(for: event)
                } else {
                    notchBody(for: event)
                }
            }
            .contextMenu {
                Button(locale.dn("notch.action.dismiss", fallback: "Dismiss")) {
                    calendarViewModel.dismissEvent(event)
                    notchViewModel.send(.hideLiveActivity(id: NotchContentRegistry.Calendar.upcoming.id))
                }
            }
        } else if isNotchless {
            LiveActivityCard(title: locale.dn("notch.calendar.noEvents", fallback: "No upcoming events")) {
                LiveActivityGlyph(systemName: "calendar", tint: LiveActivityCardStyle.secondary)
            }
        } else {
            LiveActivityExpandedLayout {
                LiveActivityGlyph(systemName: "calendar", tint: LiveActivityColor.secondary)
            } content: {
                Text(locale.dn("notch.calendar.noEvents", fallback: "No upcoming events"))
                    .font(LiveActivityFont.row)
                    .foregroundStyle(LiveActivityColor.secondary)
            }
        }
    }

    private func card(for event: EKEvent) -> some View {
        LiveActivityCard(
            title: calendarViewModel.displayTitle(for: event),
            value: calendarViewModel.expandedCountdownText,
            valueColor: .red,
            detail: subtitle(for: event)
        ) {
            LiveActivityGlyph(systemName: "calendar", tint: .red)
        } control: {
            if let url = Self.meetingURL(for: event) {
                joinButton(url: url)
                    .buttonStyle(LiveActivityCardPillStyle())
            }
        }
    }

    private func notchBody(for event: EKEvent) -> some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: "calendar", tint: .red)
        } trailingEar: {
            if let countdown = calendarViewModel.expandedCountdownText {
                Text(verbatim: countdown)
                    .foregroundStyle(.red)
            }
        } content: {
            HStack(alignment: .center, spacing: 12) {
                LiveActivityTitleStack(
                    title: calendarViewModel.displayTitle(for: event),
                    subtitle: subtitle(for: event)
                )
                Spacer(minLength: 8)
                if let url = Self.meetingURL(for: event) {
                    joinButton(url: url)
                        .buttonStyle(LiveActivityCapsuleButtonStyle(tint: .blue))
                }
            }
        }
    }

    private func joinButton(url: URL) -> some View {
        Button {
            NSWorkspace.shared.open(url)
            notchViewModel.send(.hideLiveActivity(id: NotchContentRegistry.Calendar.upcoming.id))
        } label: {
            Text(locale.dn("notch.calendar.join", fallback: "Join"))
        }
    }

    /// "15:30–16:00 · Room 4", or "All Day" for an all-day event.
    private func subtitle(for event: EKEvent) -> String {
        var parts: [String] = []
        if event.isAllDay {
            parts.append(locale.dn("notch.calendar.allDay", fallback: "All Day"))
        } else {
            parts.append("\(timeString(from: event.startDate))–\(timeString(from: event.endDate))")
        }
        if let location = calendarViewModel.displayLocation(for: event), !location.isEmpty {
            parts.append(location)
        }
        return parts.joined(separator: " · ")
    }

    static func meetingURL(for event: EKEvent) -> URL? {
        guard let url = event.url, isVideoCall(url: url) else { return nil }
        return url
    }

    private func timeString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private static func isVideoCall(url: URL) -> Bool {
        let host = url.host?.lowercased() ?? ""
        return host.contains("zoom.us") ||
        host.contains("meet.google.com") ||
        host.contains("teams.microsoft.com") ||
        host.contains("webex.com")
    }
}
