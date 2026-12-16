import SwiftUI
internal import EventKit

/// Compact calendar: the calendar glyph on the left and the countdown ("12m") on the right. The bubble
/// shows the countdown alone, so it carries live data rather than a logo.
struct CalendarMinimalNotchView: NotchCompactView {
    @ObservedObject var calendarViewModel: CalendarViewModel

    var compactLeading: some View {
        LiveActivityGlyph(systemName: "calendar", tint: .red)
    }

    var compactTrailing: some View {
        if let countdown = calendarViewModel.compactCountdownText {
            Text(verbatim: countdown)
                .foregroundStyle(.red)
        }
    }

    var minimal: some View {
        Text(verbatim: calendarViewModel.compactCountdownText ?? "")
            .font(.system(size: 15, weight: .semibold).monospacedDigit())
            .foregroundStyle(.red)
    }
}
