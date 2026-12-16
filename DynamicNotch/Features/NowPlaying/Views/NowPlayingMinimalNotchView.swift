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
    
    private var artworkSize: CGFloat {
        isNotchlessScreen ? 19 : 22
    }

    private var artworkCornerRadius: CGFloat {
        // Concentric with the outer capsule cap (R=15.5pt, inset=6pt -> r=9.5pt) on Dynamic Island,
        // and concentric continuous squircle on notched displays.
        isNotchlessScreen ? artworkSize / 2 : 6
    }

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? 6 : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? 6 : 14 }

    var compactLeading: some View {
        ArtworkView(
            nowPlayingViewModel: nowPlayingViewModel,
            width: artworkSize,
            height: artworkSize,
            cornerRadius: artworkCornerRadius,
            usesFlipAnimation: true
        )
    }
    
    var compactTrailing: some View {
        LightweightNowPlayingEqualizerView(
            isPlaying: resolvedSnapshot.isPlaying,
            colors: [
                nowPlayingViewModel.artworkPalette.equalizerHighlightColor,
                nowPlayingViewModel.artworkPalette.equalizerBaseColor
            ],
            barHeight: isNotchlessScreen ? 16 : 18,
            barWidth: 2.1,
            spectrumProvider: nowPlayingViewModel.audioSpectrum,
            useLiveAudio: settings.isNowPlayingLiveVisualizerEnabled
        )
        .frame(width: 22, height: artworkSize)
    }

    var minimal: some View {
        ArtworkView(
            nowPlayingViewModel: nowPlayingViewModel,
            width: 18,
            height: 18,
            cornerRadius: 5,
            usesFlipAnimation: true
        )
    }
}
