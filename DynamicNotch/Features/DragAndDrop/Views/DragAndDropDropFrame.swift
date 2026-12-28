import SwiftUI

/// Geometry of the drop tiles. The tiles sit at the bottom of the frame, `bottomInset` above the
/// bottom edge, so the AppKit drop view can hit-test them from the bottom up.
enum DragAndDropDropGeometry {
    static func tileHeight(isNotchless: Bool) -> CGFloat {
        isNotchless ? LiveActivityCardStyle.tileHeight : 72
    }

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
    var earGlyph: some View {
        glyph(color: color)
    }

    @ViewBuilder
    func glyph(color: Color) -> some View {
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
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale

    let targets: [DragAndDropTarget]
    let targetedDropTarget: DragAndDropTarget?

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: (targetedDropTarget ?? targets.first)?.earTitle(locale: locale) ?? "",
            value: locale.dn("notch.dragDrop.dropHere", fallback: "Drop here")
        ) {
            (targetedDropTarget ?? targets.first)?.earGlyph
        } content: {
            tiles
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            if let first = targets.first {
                first.earGlyph
            }
        } trailingEar: {
            earHint
        } content: {
            tiles
        }
    }

    private var tiles: some View {
        HStack(spacing: DragAndDropDropGeometry.tileSpacing) {
            ForEach(targets, id: \.self) { target in
                DragAndDropTileView(target: target, isTargeted: targetedDropTarget == target)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: DragAndDropDropGeometry.tileHeight(isNotchless: isNotchless))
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
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale

    let target: DragAndDropTarget
    let isTargeted: Bool

    var body: some View {
        if isNotchless {
            cardTile
        } else {
            notchTile
        }
    }

    /// Quiet grey on the island card; the hovered target takes its colour.
    private var cardTile: some View {
        let color = isTargeted ? target.color : LiveActivityCardStyle.secondary
        return RoundedRectangle(cornerRadius: LiveActivityCardStyle.innerCornerRadius, style: .continuous)
            .fill(isTargeted ? target.color.opacity(0.2) : LiveActivityCardStyle.fill)
            .overlay {
                VStack(spacing: 6) {
                    target.glyph(color: color)
                    Text(verbatim: target.earTitle(locale: locale))
                        .font(.system(size: 12))
                        .foregroundStyle(color)
                }
            }
            .animation(.snappy(duration: 0.2), value: isTargeted)
    }

    private var notchTile: some View {
        let shape = RoundedRectangle(cornerRadius: LiveActivityLayout.tileCornerRadius, style: .continuous)
        return shape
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
