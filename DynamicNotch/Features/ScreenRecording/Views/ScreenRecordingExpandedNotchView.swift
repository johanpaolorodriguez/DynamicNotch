import SwiftUI

struct ScreenRecordingExpandedNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @ObservedObject var viewModel: ScreenRecordingViewModel
    @Environment(\.locale) private var locale
    @State private var isBlinking = false

    var body: some View {
        Group {
            if isNotchless {
                card
            } else {
                notchBody
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                isBlinking = true
            }
        }
        .onDisappear {
            isBlinking = false
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: locale.dn("notch.screenRecording.title", fallback: "Screen Recording"),
            value: viewModel.formattedDuration,
            valueColor: .red
        ) {
            recordingDot
        } control: {
            Button(locale.dn("notch.timer.stop", fallback: "Stop")) {
                viewModel.stopRecording()
            }
            .buttonStyle(LiveActivityCardPillStyle())
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            recordingDot
        } trailingEar: {
            Text(viewModel.formattedDuration)
                .font(LiveActivityFont.ear)
                .foregroundStyle(.red)
        } content: {
            HStack(alignment: .center) {
                LiveActivityTitleStack(
                    title: locale.dn("notch.screenRecording.title", fallback: "Screen Recording")
                )
                Spacer(minLength: 8)
                stopButton
            }
        }
    }

    private var recordingDot: some View {
        Circle()
            .fill(Color.red)
            .frame(width: 10, height: 10)
            .opacity(isBlinking ? 0.4 : 1.0)
    }

    /// The stop ring: one control, as the HIG allows for recording.
    private var stopButton: some View {
        Button(action: {
            viewModel.stopRecording()
        }) {
            ZStack {
                Circle()
                    .fill(Color.black.opacity(0.4))
                    .frame(width: 44, height: 44)

                Circle()
                    .stroke(Color.white, lineWidth: 2.5)
                    .frame(width: 44, height: 44)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 1.0, green: 0.23, blue: 0.19))
                    .frame(width: 16, height: 16)
            }
        }
        .buttonStyle(.plain)
    }
}
