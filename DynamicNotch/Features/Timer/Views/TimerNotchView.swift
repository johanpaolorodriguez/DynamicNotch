import SwiftUI

struct TimerNotchView: View {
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
                TimerMinimalNotchViewInternal(source: source, viewModel: vm)
                
            case .local(let vm):
                TimerMinimalNotchViewInternal(source: source, viewModel: vm)
            }
        }
    }
}

private struct TimerMinimalNotchViewInternal<VM: ObservableObject>: NotchCompactView {
    let source: TimerSource
    
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    @ObservedObject var viewModel: VM

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }

    /// Timer glyph and time left, the same ear placement as the expanded view.
    var compactLeading: some View {
        LiveActivityGlyph(systemName: "timer", tint: .orange)
    }

    var compactTrailing: some View {
        TimerCountdownText(source: source, font: LiveActivityFont.compactValue(isNotchless: isNotchlessScreen))
    }

    /// The bubble shows the time left, not the ring.
    var minimal: some View {
        TimerCountdownText(source: source, font: LiveActivityFont.rowDetail)
    }
}
