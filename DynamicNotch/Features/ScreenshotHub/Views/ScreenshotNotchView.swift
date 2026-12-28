import SwiftUI

/// The screenshot card on the shared frame: the camera glyph in the left ear, the save location in
/// the right ear, and the thumbnail as the body. The thumbnail drags out, and a click opens Markup.
/// There are no buttons in the frame; Copy and Delete move to the context menu.
struct ScreenshotNotchView: View {
    static let cardThumbnailHeight: CGFloat = 36

    @Environment(\.isNotchlessScreen) private var isNotchless
    @ObservedObject var screenshotViewModel: ScreenshotViewModel
    @Environment(\.locale) private var locale

    var body: some View {
        Group {
            if isNotchless {
                card
            } else {
                notchBody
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

    private var card: some View {
        HStack(spacing: 12) {
            thumbnail
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title)
                    .font(LiveActivityCardStyle.titleFont)
                    .foregroundStyle(LiveActivityCardStyle.text)
                    .truncationMode(.middle)
                Text(verbatim: dragHint)
                    .foregroundStyle(LiveActivityCardStyle.secondary)
            }
            Spacer(minLength: 0)
            Text(verbatim: screenshotViewModel.savedLocation)
                .foregroundStyle(LiveActivityCardStyle.secondary)
        }
        .font(LiveActivityCardStyle.bodyFont)
        .lineLimit(1)
        .frame(height: Self.cardThumbnailHeight)
        .liveActivityCardInsets()
    }

    private var notchBody: some View {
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
                    subtitle: dragHint
                )
            }
        }
    }

    private var dragHint: String {
        locale.dn("notch.screenshot.dragHint", fallback: "Drag to share · click to mark up")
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
                    .frame(width: isNotchless ? 56 : 64, height: isNotchless ? Self.cardThumbnailHeight : 44)
                    .clipShape(RoundedRectangle(
                        cornerRadius: isNotchless ? LiveActivityCardStyle.innerCornerRadius : LiveActivityLayout.tileCornerRadius - 6,
                        style: .continuous
                    ))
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
