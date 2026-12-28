//
//  NowPlayingExpandedNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

struct NowPlayingExpandedNotchView: View {
    @Environment(\.isNotchlessScreen) var isNotchlessScreen
    @Environment(\.locale) private var locale

    @ObservedObject var nowPlayingViewModel: NowPlayingViewModel
    @ObservedObject var settings: MediaAndFilesSettingsStore
    @ObservedObject var applicationSettings: ApplicationSettingsStore

    let onOpenPlaybackSource: @MainActor () -> Void

    @State private var scrubProgress: CGFloat?
    private let detailedPresentationSource = "nowPlaying.notch.expanded"

    private var resolvedSnapshot: NowPlayingSnapshot {
        nowPlayingViewModel.snapshot ?? NowPlayingSnapshot(
            title: locale.dn("notch.nowPlaying.nothingPlaying", fallback: "Nothing Playing"),
            artist: locale.dn("notch.nowPlaying.startPlayback", fallback: "Start playback to see live metadata"),
            album: "Nothing Playing",
            duration: 0,
            elapsedTime: 0,
            playbackRate: 0,
            artworkData: nil,
            refreshedAt: .now
        )
    }

    /// Width of the title and artist lines: the island minus the shared horizontal padding. On the
    /// floating island they sit beside the artwork tile, with the spectrum in the corner.
    private var bodyWidth: CGFloat {
        let full = LiveActivityLayout.expandedWidth - 2 * LiveActivityLayout.horizontalPadding(isNotchless: isNotchlessScreen)
        guard isNotchlessScreen else { return full }
        return full - Self.cardArtworkSize - 2 * Self.cardTitleSpacing - Self.spectrumWidth
    }

    static let spectrumWidth: CGFloat = 22
    /// The island card: artwork beside the title, then scrubber and transport.
    private static let cardArtworkSize: CGFloat = 48
    private static let cardTitleSpacing: CGFloat = 14
    private static let cardScrubberSpacing: CGFloat = 12
    private static let cardScrubberHeight: CGFloat = 18
    private static let cardTransportSpacing: CGFloat = 8
    private static let cardTransportHeight: CGFloat = 26
    static let cardHeight = LiveActivityCardStyle.verticalPadding * 2 + cardArtworkSize
        + cardScrubberSpacing + cardScrubberHeight + cardTransportSpacing + cardTransportHeight

    var body: some View {
        let snapshot = resolvedSnapshot

        return TimelineView(.periodic(from: .now, by: progressTick(for: snapshot))) { context in
            timelineContent(snapshot: snapshot, at: context.date)
        }
        .onAppear {
            nowPlayingViewModel.setDetailedPresentationActive(
                true,
                source: detailedPresentationSource
            )
        }
        .onDisappear {
            nowPlayingViewModel.setDetailedPresentationActive(
                false,
                source: detailedPresentationSource
            )
        }
    }

    private func timelineContent(snapshot: NowPlayingSnapshot, at date: Date) -> AnyView {
        let elapsedTime = nowPlayingViewModel.snapshot != nil ? nowPlayingViewModel.elapsedTime(at: date) : snapshot.elapsedTime
        let progress = progressValue(elapsedTime: elapsedTime, duration: snapshot.duration)
        let displayedProgress = min(max(scrubProgress ?? progress, 0), 1)
        let displayedElapsedTime = snapshot.duration > 0 ? TimeInterval(displayedProgress) * snapshot.duration : elapsedTime

        if isNotchlessScreen {
            return AnyView(VStack(spacing: 0) {
                HStack(spacing: Self.cardTitleSpacing) {
                    artwork(snapshot: snapshot, size: Self.cardArtworkSize, cornerRadius: LiveActivityCardStyle.innerCornerRadius)
                    trackInfo(snapshot: snapshot)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    spectrum(snapshot: snapshot, barHeight: 16, barWidth: 2.2)
                        .frame(width: Self.spectrumWidth, height: 16)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
                .frame(height: Self.cardArtworkSize)
                progressBar(snapshot: snapshot, progress: displayedProgress, elapsed: displayedElapsedTime)
                    .frame(height: Self.cardScrubberHeight)
                    .padding(.top, Self.cardScrubberSpacing)
                transport(snapshot: snapshot)
                    .padding(.top, Self.cardTransportSpacing)
            }
            .liveActivityCardInsets())
        }

        return AnyView(LiveActivityExpandedLayout {
            artworkEar(snapshot: snapshot)
        } trailingEar: {
            spectrum(snapshot: snapshot, barHeight: 16, barWidth: 2.2)
                .frame(width: 22, height: 16)
        } content: {
            VStack(alignment: .leading, spacing: 5) {
                trackInfo(snapshot: snapshot)
                PlayerProgressBar(
                    progress: displayedProgress,
                    displayedElapsedTime: displayedElapsedTime,
                    duration: snapshot.duration,
                    isInteractive: snapshot.duration > 0,
                    onScrubChanged: { newProgress in
                        scrubProgress = newProgress
                    },
                    onScrubEnded: { newProgress in
                        nowPlayingViewModel.seek(to: snapshot.duration * TimeInterval(newProgress))
                        scrubProgress = nil
                    },
                    style: .liveActivity
                )
                transport(snapshot: snapshot)
            }
        })
    }

    private func progressBar(snapshot: NowPlayingSnapshot, progress: CGFloat, elapsed: TimeInterval) -> some View {
        PlayerProgressBar(
            progress: progress,
            displayedElapsedTime: elapsed,
            duration: snapshot.duration,
            isInteractive: snapshot.duration > 0,
            onScrubChanged: { newProgress in
                scrubProgress = newProgress
            },
            onScrubEnded: { newProgress in
                nowPlayingViewModel.seek(to: snapshot.duration * TimeInterval(newProgress))
                scrubProgress = nil
            },
            style: .liveActivity
        )
    }

    /// Artwork in the left ear. Tapping it opens the playback source, as the title does.
    private func artworkEar(snapshot: NowPlayingSnapshot) -> some View {
        artwork(snapshot: snapshot, size: LiveActivityLayout.earArtworkSize, cornerRadius: 6)
    }

    private func artwork(snapshot: NowPlayingSnapshot, size: CGFloat, cornerRadius: CGFloat) -> some View {
        Button(action: {
            openPlaybackSource()
        }) {
            ArtworkView(
                nowPlayingViewModel: nowPlayingViewModel,
                width: size,
                height: size,
                cornerRadius: cornerRadius,
                usesFlipAnimation: true
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PlaybackSourceButtonStyle())
        .disabled(!nowPlayingViewModel.canOpenPlaybackSource)
    }

    /// Title over artist. Both lines scroll when they are too long for the island.
    private func trackInfo(snapshot: NowPlayingSnapshot) -> some View {
        Button(action: {
            openPlaybackSource()
        }) {
            VStack(alignment: .leading, spacing: 1) {
                MarqueeText(
                    .constant(displayTitle(for: snapshot)),
                    font: isNotchlessScreen ? .system(size: 15, weight: .medium) : LiveActivityFont.title,
                    nsFont: .headline,
                    textColor: LiveActivityColor.primary,
                    backgroundColor: .clear,
                    minDuration: 2.0,
                    frameWidth: bodyWidth
                )

                MarqueeText(
                    .constant(displayArtist(for: snapshot)),
                    font: isNotchlessScreen ? .system(size: 15) : LiveActivityFont.subtitle,
                    nsFont: .headline,
                    textColor: isNotchlessScreen ? LiveActivityCardStyle.text : LiveActivityColor.secondary,
                    backgroundColor: .clear,
                    minDuration: 3.0,
                    frameWidth: bodyWidth
                )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PlaybackSourceButtonStyle())
        .disabled(!nowPlayingViewModel.canOpenPlaybackSource)
    }

    /// Spectrum in the right ear, and the bubble's spectrum. Same bars, tinted from the artwork.
    private func spectrum(snapshot: NowPlayingSnapshot, barHeight: CGFloat, barWidth: CGFloat) -> some View {
        LightweightNowPlayingEqualizerView(
            isPlaying: snapshot.isPlaying || nowPlayingViewModel.isPausedSourceAudible,
            colors: [
                nowPlayingViewModel.artworkPalette.equalizerHighlightColor,
                nowPlayingViewModel.artworkPalette.equalizerBaseColor
            ],
            barHeight: barHeight,
            barWidth: barWidth,
            spectrumProvider: nowPlayingViewModel.audioSpectrum,
            useLiveAudio: settings.isNowPlayingLiveVisualizerEnabled
        )
    }

    /// Transport only: back, play or pause, forward. Favourite and output picker stay behind the click.
    private func transport(snapshot: NowPlayingSnapshot) -> some View {
        HStack(spacing: 22) {
            PlayerControlButton(
                systemImage: "backward.fill",
                fontSize: isNotchlessScreen ? 17 : 20,
                width: 48,
                height: isNotchlessScreen ? Self.cardTransportHeight : 34,
                feedbackStyle: .backward
            ) {
                nowPlayingViewModel.previousTrack()
            }

            PlayerControlButton(
                systemImage: snapshot.isPlaying ? "pause.fill" : "play.fill",
                fontSize: isNotchlessScreen ? 22 : 26,
                width: 48,
                height: isNotchlessScreen ? Self.cardTransportHeight : 34,
                feedbackStyle: .playPause
            ) {
                nowPlayingViewModel.togglePlayPause()
            }

            PlayerControlButton(
                systemImage: "forward.fill",
                fontSize: isNotchlessScreen ? 17 : 20,
                width: 48,
                height: isNotchlessScreen ? Self.cardTransportHeight : 34,
                feedbackStyle: .forward
            ) {
                nowPlayingViewModel.nextTrack()
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func displayTitle(for snapshot: NowPlayingSnapshot) -> String {
        snapshot.title.trimmed.isEmpty ? locale.dn("notch.nowPlaying.unknownTrack", fallback: "Unknown Track") : snapshot.title
    }

    private func displayArtist(for snapshot: NowPlayingSnapshot) -> String {
        snapshot.artist.trimmed.isEmpty ? locale.dn("notch.nowPlaying.unknownArtist", fallback: "Unknown Artist") : snapshot.artist
    }

    private func progressValue(elapsedTime: TimeInterval, duration: TimeInterval) -> CGFloat {
        guard duration > 0 else { return 0 }
        return min(max(CGFloat(elapsedTime / duration), 0), 1)
    }

    private func progressTick(for snapshot: NowPlayingSnapshot) -> TimeInterval {
        snapshot.isPlaying ? 0.25 : 30.0
    }

    private func openPlaybackSource() {
        guard nowPlayingViewModel.canOpenPlaybackSource else { return }
        nowPlayingViewModel.openPlaybackSource()
        if !applicationSettings.isCloseAtFocusLiveActivityEnabled {
            onOpenPlaybackSource()
        }
    }
}
