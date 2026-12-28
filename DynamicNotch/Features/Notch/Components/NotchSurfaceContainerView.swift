import SwiftUI

struct NotchSurfaceContainerView: View {
    @ObservedObject var notchViewModel: NotchViewModel
    @ObservedObject var settingsViewModel: SettingsViewModel
    
    var body: some View {
        notchSurface
            .overlay {
                contentOverlayWrapped
            }
    }
    
    @ViewBuilder
    private var notchSurface: some View {
        let isDynamicIsland = notchViewModel.isDynamicIsland
        NotchBackgroundSurface(
            topCornerRadius: notchViewModel.interactiveCornerRadius.top,
            bottomCornerRadius: notchViewModel.interactiveCornerRadius.bottom,
            isDynamicIsland: isDynamicIsland,
            dynamicIslandCornerRadius: notchViewModel.dynamicIslandCornerRadius,
            strokeColor: shouldShowStroke ? visibleStrokeColor : .clear,
            strokeWidth: isDynamicIsland ? LiveActivityLayout.Island.strokeWidth : 2,
            height: notchViewModel.interactiveNotchSize.height,
            baseWidth: notchViewModel.notchModel.baseWidth,
            baseHeight: notchViewModel.notchModel.baseHeight
        )
        .shadow(
            color: isTall ? .black.opacity(isDynamicIsland ? 0.4 : 0.2) : .clear,
            radius: isDynamicIsland ? 12 : 20,
            y: isDynamicIsland ? 8 : 0
        )
        .scaleEffect(
            x: shouldApplyPressScale ? notchViewModel.pressScale : 1,
            y: shouldApplyPressScale ? notchViewModel.pressScale : 1,
            anchor: isDynamicIsland ? .center : .top
        )
        .scaleEffect(
            notchViewModel.collapseScale,
            anchor: notchViewModel.isDynamicIsland ? .center : .top
        )
    }
    
    @ViewBuilder
    private var contentOverlayWrapped: some View {
        let isDynamicIsland = notchViewModel.isDynamicIsland
        let presentedSize = notchViewModel.presentedNotchSize
        if notchViewModel.isDynamicIsland {
            contentOverlay
                .environment(\.isNotchlessScreen, true)
                .frame(width: presentedSize.width, height: presentedSize.height)
                .mask {
                    DynamicIslandShape(
                        cornerRadius: max(0, notchViewModel.dynamicIslandCornerRadius - 2)
                    )
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
                        .scaleEffect(
                            x: shouldApplyPressScale ? notchViewModel.pressScale : 1,
                            y: shouldApplyPressScale ? notchViewModel.pressScale : 1,
                            anchor: isDynamicIsland ? .center : .top
                        )
                        .scaleEffect(
                            notchViewModel.collapseScale,
                            anchor: notchViewModel.isDynamicIsland ? .center : .top
                        )
                }
        } else {
            contentOverlay
                .environment(\.isNotchlessScreen, false)
                .frame(width: presentedSize.width, height: presentedSize.height)
                .mask {
                    NotchShape(
                        topCornerRadius: max(0, notchViewModel.interactiveCornerRadius.top - 2),
                        bottomCornerRadius: max(0, notchViewModel.interactiveCornerRadius.bottom - 2)
                    )
                    .padding(.horizontal, 5)
                    .padding(.bottom, 3)
                    .scaleEffect(
                        x: shouldApplyPressScale ? notchViewModel.pressScale : 1,
                        y: shouldApplyPressScale ? notchViewModel.pressScale : 1,
                        anchor: isDynamicIsland ? .center : .top
                    )
                    .scaleEffect(
                        notchViewModel.collapseScale,
                        anchor: notchViewModel.isDynamicIsland ? .center : .top
                    )
                }
        }
    }
    
    @ViewBuilder
    private var contentOverlay: some View {
        if let content = notchViewModel.displayedContent {
            renderedContentView(for: content)
                .scaleEffect(
                    x: shouldApplyPressScale ? notchViewModel.pressScale : 1,
                    y: shouldApplyPressScale ? notchViewModel.pressScale : 1,
                    anchor: notchViewModel.isDynamicIsland ? .center : .top
                )
                .scaleEffect(
                    notchViewModel.collapseScale,
                    anchor: notchViewModel.isDynamicIsland ? .center : .top
                )

                .resizeAwareBlur(
                    size: notchViewModel.interactiveNotchSize,
                    baseSize: notchViewModel.displayedBaseNotchSize,
                    baseHeight: notchViewModel.notchModel.baseHeight,
                    anchor: .center,
                    isResizeEffectEnabled: content.usesContentResizeEffect,
                    interactiveBlur: notchViewModel.contentResizeBlurRadius,
                    interactiveOpacity: notchViewModel.contentResizeOpacity,
                    swipeProgress: notchViewModel.easedSwipeStretchProgress,
                    swipeInteraction: notchViewModel.swipeInteraction
                )
                .id(notchViewModel.displayedPresentationID)
                .transition(
                    notchViewModel.contentTransition(
                        notchWidth: notchViewModel.presentedNotchSize.width,
                        notchHeight: notchViewModel.presentedNotchSize.height,
                        baseWidth: notchViewModel.notchModel.baseWidth,
                        baseHeight: notchViewModel.notchModel.baseHeight,
                        isExpandedPresentation: notchViewModel.isDisplayingExpandedLiveActivity
                    )
                )
        }
    }
    
    @MainActor
    @ViewBuilder
    private func renderedContentView(for content: NotchContentProtocol) -> some View {
        Group {
            if notchViewModel.isDisplayingExpandedLiveActivity {
                content.expandedView()
            } else {
                content.compactView()
            }
        }
        .id(content.id)
        .environment(
            \.notchBaseSize,
            CGSize(width: notchViewModel.notchModel.baseWidth, height: notchViewModel.notchModel.baseHeight)
        )
        .environment(
            \.notchCompactPresentationStyle,
            .compact
        )
        .environment(\.onScrubbingChanged) { [weak notchViewModel] isScrubbing in
            notchViewModel?.isScrubbingContent = isScrubbing
            notchViewModel?.isHoveringScrollableContent = isScrubbing
        }
    }
    
    private var shouldApplyPressScale: Bool {
        notchViewModel.shouldApplyPressScale
    }
    
    private var isTall: Bool {
        notchViewModel.presentedNotchSize.height >= notchViewModel.notchModel.baseHeight + 30
    }

    private var visibleStrokeColor: Color {
        // The floating island's outline is part of its look, pill and card alike: one grey, whatever
        // the activity's tint. The size and stroke settings previews keep their own.
        if notchViewModel.isDynamicIsland, !isSettingsPreview {
            return LiveActivityCardStyle.outline
        }
        let strokeOpacity = settingsViewModel.application.notchStrokeOpacity
        let baseColor = notchViewModel.displayedContent?.strokeColor ?? notchViewModel.cachedStrokeColor
        return baseColor.opacity(strokeOpacity)
    }
    
    private var isSettingsPreview: Bool {
        let size = NotchContentRegistry.NotchSize.self
        return [size.width.id, size.height.id, size.strokeOpacity.id].contains(notchViewModel.displayedContent?.id)
    }

    private var shouldShowStroke: Bool {
        let isStrokeEnabled = settingsViewModel.application.isShowNotchStrokeEnabled || notchViewModel.displayedContent?.id == NotchContentRegistry.NotchSize.strokeOpacity.id
        // The floating island keeps its outline at rest too.
        return isStrokeEnabled && (notchViewModel.isDynamicIsland || notchViewModel.shouldRenderStroke)
    }
}
