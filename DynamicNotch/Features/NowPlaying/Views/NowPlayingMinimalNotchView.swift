//
//  NowPlayingMinimalNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

struct NowPlayingMinimalNotchView: NotchCompactView {
    @Environment(\.isNotchlessScreen) var isNotchlessScreen

    @ObservedObject var nowPlayingViewModel: NowPlayingViewModel
    @ObservedObject var settings: MediaAndFilesSettingsStore

    private var resolvedSnapshot: NowPlayingSnapshot {
        nowPlayingViewModel.snapshot ?? NowPlayingSnapshot(
            title: "Nothing Playing",
            artist: "Nothing artists",
            album: "",
            duration: 0,
            elapsedTime: 0,
            playbackRate: 0,
            artworkData: nil,
            refreshedAt: .now
        )
    }

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }

    private var artworkSize: CGFloat {
        isNotchlessScreen ? LiveActivityLayout.Island.markSize : LiveActivityLayout.earArtworkSize
    }

    /// Artwork in the left ear, the same placement as the expanded view.
    var compactLeading: some View {
        ArtworkView(
            nowPlayingViewModel: nowPlayingViewModel,
            width: artworkSize,
            height: artworkSize,
            cornerRadius: isNotchlessScreen ? 5 : 6,
            usesFlipAnimation: true
        )
    }

    /// Spectrum in the right ear. On the island: the design's four bars (3 pt wide, 3 pt apart, 15 pt
    /// tall) in one vivid artwork colour, the same as in the bubble.
    @ViewBuilder
    var compactTrailing: some View {
        if isNotchlessScreen {
            islandSpectrum
        } else {
            spectrum(barHeight: 16, barWidth: 2.2)
                .frame(width: 22, height: 16)
        }
    }

    /// The bubble keeps the live spectrum, not a logo (HIG minimal).
    @ViewBuilder
    var minimal: some View {
        if isNotchlessScreen {
            islandSpectrum
        } else {
            spectrum(barHeight: 18, barWidth: 2.4)
                .frame(width: 24, height: 18)
        }
    }

    private enum IslandBars {
        static let count = 4
        static let width: CGFloat = 3
        static let spacing: CGFloat = 3
        static let height: CGFloat = 15
        /// Paused: still bars at the design's heights, so it still reads as music.
        static let pausedHeights: [CGFloat] = [8, 14, 9, 15]
        static var frameWidth: CGFloat { CGFloat(count) * width + CGFloat(count - 1) * spacing }
    }

    private var islandColor: NSColor { nowPlayingViewModel.artworkPalette.islandSpectrumColor }

    private var isSpectrumMoving: Bool {
        resolvedSnapshot.isPlaying || nowPlayingViewModel.isPausedSourceAudible
    }

    @ViewBuilder
    private var islandSpectrum: some View {
        if isSpectrumMoving {
            LightweightNowPlayingEqualizerView(
                isPlaying: true,
                colors: [islandColor],
                barHeight: IslandBars.height,
                barWidth: IslandBars.width,
                spectrumProvider: nowPlayingViewModel.audioSpectrum,
                useLiveAudio: settings.isNowPlayingLiveVisualizerEnabled,
                barCount: IslandBars.count,
                barSpacing: IslandBars.spacing
            )
            .frame(width: IslandBars.frameWidth, height: IslandBars.height)
        } else {
            HStack(spacing: IslandBars.spacing) {
                ForEach(Array(IslandBars.pausedHeights.enumerated()), id: \.offset) { _, height in
                    Capsule()
                        .frame(width: IslandBars.width, height: height)
                }
            }
            .foregroundStyle(Color(nsColor: islandColor))
            .frame(width: IslandBars.frameWidth, height: IslandBars.height)
        }
    }

    private func spectrum(barHeight: CGFloat, barWidth: CGFloat) -> some View {
        LightweightNowPlayingEqualizerView(
            isPlaying: isSpectrumMoving,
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
}
