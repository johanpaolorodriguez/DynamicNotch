import SwiftUI

/// The screenshot card on the shared frame: the camera glyph in the left ear, the save location in
/// the right ear, and the thumbnail as the body. The thumbnail drags out, and a click opens Markup.
/// There are no buttons in the frame; Copy and Delete move to the context menu.
struct ScreenshotNotchView: View {
    @ObservedObject var screenshotViewModel: ScreenshotViewModel
    @Environment(\.locale) private var locale

    var body: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: "camera.viewfinder", tint: LiveActivityColor.primary)
        } trailingEar: {
            Text(verbatim: screenshotViewModel.savedLocation)
                .foregroundStyle(LiveActivityColor.secondary)
        } content: {
            HStack(spacing: 12) {
                thumbnail
                LiveActivityTitleStack(
                    title: title,
                    subtitle: locale.dn("notch.screenshot.dragHint", fallback: "Drag to share · click to mark up")
                )
            }
        }
        .contextMenu {
            Button(locale.dn("notch.action.copy", fallback: "Copy")) {
                screenshotViewModel.copyImageToClipboard()
            }
            Button(locale.dn("notch.action.delete", fallback: "Delete"), role: .destructive) {
                screenshotViewModel.deleteScreenshot()
            }
        }
    }

    private var title: String {
        guard let screenshot = screenshotViewModel.activeScreenshot else {
            return locale.dn("notch.screenshot.title", fallback: "Screenshot")
        }
        return URL(fileURLWithPath: screenshot.fileName).deletingPathExtension().lastPathComponent
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let screenshot = screenshotViewModel.activeScreenshot {
            Button(action: {
                screenshotViewModel.openEditingWindow()
            }) {
                Image(nsImage: screenshot.previewImage)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFill()
                    .frame(width: 64, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: LiveActivityLayout.tileCornerRadius - 6, style: .continuous))
            }
            .buttonStyle(.plain)
            .onDrag {
                screenshotViewModel.markAsDropped()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    screenshotViewModel.dismiss()
                }
                return screenshotViewModel.makeItemProvider(for: screenshot)
            }
        }
    }
}
