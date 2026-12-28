import SwiftUI

struct TimerExpandedNotchView: View {
    /// The digits and round buttons on the island card, and their gap to the header.
    static let cardRowHeight: CGFloat = 48
    static let cardSpacing: CGFloat = 8

    let source: TimerSource
    
    init(source: TimerSource) {
        self.source = source
    }
    
    init(timerViewModel: TimerViewModel) {
        self.source = .system(timerViewModel)
    }
    
    var body: some View {
        Group {
            switch source {
            case .system(let vm):
                TimerExpandedNotchViewInternal(source: source, viewModel: vm)
                
            case .local(let vm):
                TimerExpandedNotchViewInternal(source: source, viewModel: vm)
            }
        }
    }
}

private struct TimerExpandedNotchViewInternal<VM: ObservableObject>: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    let source: TimerSource
    
    @Environment(\.locale) private var locale
    @ObservedObject var viewModel: VM
    @State private var isControlActionRunning = false
    
    private var pauseButtonSymbol: String {
        source.isPaused ? "play.fill" : "pause.fill"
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
            title: locale.dn("notch.timer.title", fallback: "Timer"),
            value: endsAtText,
            bodySpacing: TimerExpandedNotchView.cardSpacing
        ) {
            LiveActivityGlyph(systemName: "timer", tint: .orange)
        } content: {
            HStack(alignment: .center) {
                countdown
                Spacer(minLength: 8)
                controls
            }
            .frame(height: TimerExpandedNotchView.cardRowHeight)
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: "timer", tint: .orange)
        } trailingEar: {
            if let endsAtText {
                Text(verbatim: endsAtText)
                    .foregroundStyle(LiveActivityColor.secondary)
            }
        } content: {
            HStack(alignment: .center) {
                countdown
                Spacer(minLength: 8)
                controls
            }
        }
    }

    /// "Ends 15:44" while running, "Paused" while paused.
    private var endsAtText: String? {
        if source.isPaused {
            return locale.dn("notch.timer.paused", fallback: "Paused")
        }
        guard let endDate = source.countdownEndDate else { return nil }
        return "\(locale.dn("notch.timer.ends", fallback: "Ends")) \(endDate.formatted(date: .omitted, time: .shortened))"
    }

    @ViewBuilder
    private var countdown: some View {
        if source.isPaused {
            countdownText(seconds: source.displayedSeconds(at: .now))
        } else {
            TimelineView(.periodic(from: countdownScheduleStart, by: 1)) { context in
                countdownText(seconds: source.displayedSeconds(at: context.date))
            }
        }
    }

    /// Two controls break the HIG's "prefer one", but the HIG names timers as the case for
    /// controls, and Apple's own Timer activity shows pause and cancel.
    private var controls: some View {
        HStack(spacing: 10) {
            Button {
                runControlAction { await source.togglePauseResume() }
            } label: {
                Image(systemName: pauseButtonSymbol)
            }
            .buttonStyle(LiveActivityRoundButtonStyle(tint: isNotchless ? LiveActivityCardStyle.text : .orange, fillOpacity: buttonFillOpacity))
            .disabled(isControlActionRunning)

            Button {
                runControlAction { await source.stopTimer() }
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(LiveActivityRoundButtonStyle(tint: isNotchless ? LiveActivityCardStyle.text : .white, fillOpacity: buttonFillOpacity))
            .disabled(isControlActionRunning)
        }
    }

    /// Grey on the card, so orange is left for the glyph and the time.
    private var buttonFillOpacity: Double { isNotchless ? 0.13 : 0.22 }

    private func runControlAction(_ action: @escaping @MainActor () async -> Void) {
        guard !isControlActionRunning else { return }
        Task { @MainActor in
            isControlActionRunning = true
            defer { isControlActionRunning = false }
            await action()
        }
    }

    private var countdownScheduleStart: Date {
        let now = Date.now
        guard let endDate = source.countdownEndDate else { return now }
        return TimerCountdownSchedule.start(endDate: endDate.addingTimeInterval(-source.countdownFlipOffset), now: now)
    }
    
    private var digitWeight: Font.Weight { isNotchless ? .semibold : .medium }

    private func countdownText(seconds: Int) -> some View {
        let hours = seconds / 3600
        
        return Text(formattedDuration(seconds))
            .font(hours > 0 ? .system(size: 34, weight: digitWeight).monospacedDigit() : .system(size: 44, weight: digitWeight).monospacedDigit())
            .monospacedDigit()
            .foregroundStyle(Color.orange)
            .contentTransition(.numericText(countsDown: false))
            .animation(.snappy(duration: 0.3), value: seconds)
    }
    
    private func formattedDuration(_ totalSeconds: Int) -> String {
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
