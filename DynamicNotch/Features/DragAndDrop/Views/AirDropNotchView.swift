//
//  AirDropNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

/// Drag frame with the AirDrop target only (the AirDrop-only drop mode).
struct AirDropNotchView: View {
    @ObservedObject var airDropViewModel: AirDropNotchViewModel

    var body: some View {
        DragAndDropDropFrame(
            targets: [.airDrop],
            targetedDropTarget: airDropViewModel.targetedDropTarget
        )
    }
}
