import SwiftUI

/// Geometry of the drop tiles. The tiles sit at the bottom of the frame, `bottomInset` above the
/// bottom edge, so the AppKit drop view can hit-test them from the bottom up.
enum DragAndDropDropGeometry {
    static let tileHeight: CGFloat = 72
    static let tileSpacing: CGFloat = 8
    static func bottomInset(isNotchless: Bool) -> CGFloat {
        LiveActivityLayout.bottomPadding(isNotchless: isNotchless)
    }

    static func horizontalInset(isNotchless: Bool) -> CGFloat {
        LiveActivityLayout.horizontalPadding(isNotchless: isNotchless)
    }
}

extension DragAndDropTarget {
    /// Small glyph for the leading ear, in the target's colour.
    @ViewBuilder
    var earGlyph: some View {
        switch self {
        case .airDrop:
            Image("airdrop.white")
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(color)
                .frame(width: LiveActivityLayout.earGlyphSize, height: LiveActivityLayout.earGlyphSize)

        case .tray:
            Image(systemName: "tray.full.fill")
                .font(.system(size: LiveActivityLayout.earGlyphSize * 0.9, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: LiveActivityLayout.earGlyphSize, height: LiveActivityLayout.earGlyphSize)
        }
    }

    func earTitle(locale: Locale) -> String {
        switch self {
        case .airDrop:
            return locale.dn("notch.dragDrop.airDrop", fallback: "AirDrop")
        case .tray:
            return locale.dn("notch.dragDrop.tray", fallback: "Tray")
        }
    }
}

/// The drag frame on the shared layout: the first target's glyph in the left ear, the hovered
/// target (or a hint) in the right ear, and one dashed tile per drop target under the camera band.
struct DragAndDropDropFrame: View {
    @Environment(\.locale) private var locale

    let targets: [DragAndDropTarget]
    let targetedDropTarget: DragAndDropTarget?

    var body: some View {
        LiveActivityExpandedLayout {
            if let first = targets.first {
                first.earGlyph
            }
        } trailingEar: {
            earHint
        } content: {
            HStack(spacing: DragAndDropDropGeometry.tileSpacing) {
                ForEach(targets, id: \.self) { target in
                    DragAndDropTileView(target: target, isTargeted: targetedDropTarget == target)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: DragAndDropDropGeometry.tileHeight)
        }
    }

    @ViewBuilder
    private var earHint: some View {
        if let targetedDropTarget {
            Text(verbatim: targetedDropTarget.earTitle(locale: locale))
                .foregroundStyle(targetedDropTarget.color)
        } else {
            Text(verbatim: locale.dn("notch.dragDrop.dropHere", fallback: "Drop here"))
                .foregroundStyle(LiveActivityColor.secondary)
        }
    }
}

/// One drop target: a dashed tile with a 16 pt corner, filled and outlined in the target's colour
/// when it is the hovered one. No buttons.
struct DragAndDropTileView: View {
    @Environment(\.locale) private var locale

    let target: DragAndDropTarget
    let isTargeted: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: LiveActivityLayout.tileCornerRadius, style: .continuous)
        shape
            .fill(target.color.opacity(isTargeted ? 0.22 : 0))
            .overlay {
                VStack(spacing: 4) {
                    target.icon()
                    Text(verbatim: target.earTitle(locale: locale))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isTargeted ? target.color : LiveActivityColor.secondary)
                }
            }
            .overlay {
                shape
                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    .foregroundStyle(target.color.opacity(isTargeted ? 0.9 : 0.3))
            }
            .animation(.snappy(duration: 0.2), value: isTargeted)
    }
}
