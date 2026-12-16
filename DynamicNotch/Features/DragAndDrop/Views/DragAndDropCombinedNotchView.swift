//
//  DragAndDropCombinedNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/25/26.
//

import SwiftUI

/// Drag frame with both drop targets, AirDrop and Tray, side by side.
struct DragAndDropCombinedNotchView: View {
    @ObservedObject var airDropViewModel: AirDropNotchViewModel

    var body: some View {
        DragAndDropDropFrame(
            targets: DragAndDropActivityMode.combined.targets,
            targetedDropTarget: airDropViewModel.targetedDropTarget
        )
    }
}
