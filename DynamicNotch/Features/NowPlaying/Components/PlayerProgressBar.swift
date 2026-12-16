//
//  PlayerProgressBar.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

/// How the scrubber labels its times. `standard` is the lock screen and the default; `liveActivity`
/// shows medium-weight text and the time remaining (-1:13) on the right, as the notch design asks.
enum PlayerProgressBarStyle: Equatable {
    case standard
    case liveActivity
}

struct PlayerProgressBar: View {
    @Environment(\.onScrubbingChanged) private var onScrubbingChanged

    let progress: CGFloat
    let displayedElapsedTime: TimeInterval
    let duration: TimeInterval
    let isInteractive: Bool
    let onScrubChanged: (CGFloat) -> Void
    let onScrubEnded: (CGFloat) -> Void
    var style: PlayerProgressBarStyle = .standard

    @State private var scaleEffect: Bool = false
    @State private var isHovering: Bool = false

    var body: some View {
        HStack(spacing: 10) {
            Text(formattedTime(displayedElapsedTime))
                .font(leadingLabelFont)
                .monospacedDigit()
                .foregroundStyle(labelColor)
                .fixedSize(horizontal: true, vertical: false)
            
            GeometryReader { proxy in
                let resolvedProgress = min(max(progress, 0), 1)
                let trackHeight: CGFloat = scaleEffect ? 11 : 7
                let filledWidth = proxy.size.width * resolvedProgress
                
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(.white.opacity(0.15))
                        .frame(height: trackHeight)
                    
                    Rectangle()
                        .fill(scaleEffect ? .white.opacity(0.8) : .white.opacity(0.5))
                        .frame(width: filledWidth, height: trackHeight)
                }
                .clipShape(Capsule(style: .continuous))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .contentShape(Rectangle())
                .onHover { isHovered in
                    guard isInteractive else { return }
                    isHovering = isHovered
                    if !scaleEffect {
                        onScrubbingChanged(isHovered)
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard isInteractive else { return }
                            scaleEffect = true
                            onScrubbingChanged(true)
                            onScrubChanged(progress(at: value.location.x, in: proxy.size.width))
                        }
                        .onEnded { value in
                            guard isInteractive else { return }
                            scaleEffect = false
                            onScrubEnded(progress(at: value.location.x, in: proxy.size.width))
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                onScrubbingChanged(isHovering)
                            }
                        }
                )
            }
            .frame(maxWidth: .infinity)
            .frame(height: 18)
            
            Text(trailingLabel)
                .font(leadingLabelFont)
                .monospacedDigit()
                .foregroundStyle(labelColor)
                .fixedSize(horizontal: true, vertical: false)
        }
        .frame(maxWidth: .infinity)
        .onDisappear {
            onScrubbingChanged(false)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: scaleEffect)
    }

    private var leadingLabelFont: Font {
        switch style {
        case .standard:
            return .system(size: 10, weight: .medium, design: .rounded)
        case .liveActivity:
            return LiveActivityFont.rowDetail
        }
    }

    private var labelColor: Color {
        switch style {
        case .standard:
            return scaleEffect ? .white : .white.opacity(0.4)
        case .liveActivity:
            return scaleEffect ? .white : LiveActivityColor.secondary
        }
    }

    private var trailingLabel: String {
        guard duration > 0 else { return "--:--" }
        switch style {
        case .standard:
            return formattedTime(duration)
        case .liveActivity:
            return "-" + formattedTime(max(duration - displayedElapsedTime, 0))
        }
    }

    private func progress(at locationX: CGFloat, in width: CGFloat) -> CGFloat {
        guard width > 0 else { return 0 }
        return min(max(locationX / width, 0), 1)
    }
    
    private func formattedTime(_ time: TimeInterval) -> String {
        guard time.isFinite else { return "--:--" }
        
        let totalSeconds = max(0, Int(time.rounded()))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
