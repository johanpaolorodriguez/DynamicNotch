//
//  TrayNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/25/26.
//

import SwiftUI

/// Drag frame with the Tray target only (the Tray-only drop mode).
struct TrayNotchView: View {
    @ObservedObject var airDropViewModel: AirDropNotchViewModel

    var body: some View {
        DragAndDropDropFrame(
            targets: [.tray],
            targetedDropTarget: airDropViewModel.targetedDropTarget
        )
    }
}
