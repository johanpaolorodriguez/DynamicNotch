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

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }

    /// Artwork in the left ear, the same placement as the expanded view.
    var compactLeading: some View {
        ArtworkView(
            nowPlayingViewModel: nowPlayingViewModel,
            width: LiveActivityLayout.earArtworkSize,
            height: LiveActivityLayout.earArtworkSize,
            cornerRadius: 6,
            usesFlipAnimation: true
        )
    }

    /// Spectrum in the right ear.
    var compactTrailing: some View {
        spectrum(barHeight: 16, barWidth: 2.2)
            .frame(width: 22, height: 16)
    }

    /// The bubble keeps the live spectrum, not a logo (HIG minimal).
    var minimal: some View {
        spectrum(barHeight: 18, barWidth: 2.4)
            .frame(width: 24, height: 18)
    }

    private func spectrum(barHeight: CGFloat, barWidth: CGFloat) -> some View {
        LightweightNowPlayingEqualizerView(
            isPlaying: resolvedSnapshot.isPlaying,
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
