//
//  BluetoothModel.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 3/2/26.
//

import SwiftUI

struct BluetoothAudioDevice: Identifiable {
    let id: UUID
    let name: String
    let address: String
    let batteryLevel: Int?
    /// Left, right and case levels when the device reports them; `batteryLevel` is the aggregate.
    let batteryParts: BluetoothBatteryParts?
    let deviceType: BluetoothAudioDeviceType

    init(
        id: UUID = UUID(),
        name: String,
        address: String,
        batteryLevel: Int?,
        batteryParts: BluetoothBatteryParts? = nil,
        deviceType: BluetoothAudioDeviceType
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.batteryLevel = batteryLevel
        self.batteryParts = batteryParts
        self.deviceType = deviceType
    }
}

extension BluetoothAudioDevice {
    func withBatteryLevel(_ batteryLevel: Int?) -> BluetoothAudioDevice {
        BluetoothAudioDevice(
            id: id,
            name: name,
            address: address,
            batteryLevel: batteryLevel,
            batteryParts: batteryParts,
            deviceType: deviceType
        )
    }

    func withBatteryParts(_ batteryParts: BluetoothBatteryParts?) -> BluetoothAudioDevice {
        BluetoothAudioDevice(
            id: id,
            name: name,
            address: address,
            batteryLevel: batteryLevel,
            batteryParts: batteryParts,
            deviceType: deviceType
        )
    }
}
