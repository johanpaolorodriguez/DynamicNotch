import SwiftUI

struct TimerExpandedNotchView: View {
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
    let source: TimerSource
    
    @Environment(\.locale) private var locale
    @ObservedObject var viewModel: VM
    @State private var isControlActionRunning = false
    
    private var pauseButtonSymbol: String {
        source.isPaused ? "play.fill" : "pause.fill"
    }
    
    var body: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: "timer", tint: .orange)
        } trailingEar: {
            endsAtLabel
        } content: {
            HStack(alignment: .center) {
                countdown
                Spacer(minLength: 8)
                controls
            }
        }
    }

    /// "Ends 15:44" while running, "Paused" while paused.
    @ViewBuilder
    private var endsAtLabel: some View {
        if source.isPaused {
            Text(locale.dn("notch.timer.paused", fallback: "Paused"))
                .foregroundStyle(LiveActivityColor.secondary)
        } else if let endDate = source.countdownEndDate {
            Text(verbatim: "\(locale.dn("notch.timer.ends", fallback: "Ends")) \(endDate.formatted(date: .omitted, time: .shortened))")
                .foregroundStyle(LiveActivityColor.secondary)
        }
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
            .buttonStyle(LiveActivityRoundButtonStyle(tint: .orange))
            .disabled(isControlActionRunning)

            Button {
                runControlAction { await source.stopTimer() }
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(LiveActivityRoundButtonStyle(tint: .white))
            .disabled(isControlActionRunning)
        }
    }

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
    
    private func countdownText(seconds: Int) -> some View {
        let hours = seconds / 3600
        
        return Text(formattedDuration(seconds))
            .font(hours > 0 ? .system(size: 34, weight: .medium).monospacedDigit() : LiveActivityFont.hero)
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
