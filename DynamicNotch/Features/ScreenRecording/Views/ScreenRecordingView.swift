//
//  ScreenRecordingView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/30/26.
//

import SwiftUI

struct ScreenRecordingView: NotchCompactView {
    var style: ScreenRecordingStyle = .detailed

    @ObservedObject var viewModel: ScreenRecordingViewModel
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    @State private var isBlinking = false

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }

    /// The blinking dot in the left ear.
    var compactLeading: some View {
        Circle()
            .fill(Color.red)
            .frame(width: 9, height: 9)
            .opacity(isBlinking ? 0.4 : 1)
    }

    /// Elapsed time in the right ear, in the same font as the expanded view.
    var compactTrailing: some View {
        if style == .detailed {
            Text(viewModel.formattedDuration)
                .font(LiveActivityFont.compactValue(isNotchless: isNotchlessScreen))
                .foregroundStyle(.red)
        }
    }

    /// Time only. The dot is dropped so the bubble fits its 44 pt circle.
    var minimal: some View {
        Text(viewModel.formattedDuration)
            .font(LiveActivityFont.rowDetail)
            .foregroundStyle(.red)
    }

    var body: some View {
        compactBody
            .onAppear {
                withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                    isBlinking = true
                }
            }
            .onDisappear {
                isBlinking = false
            }
    }
}
