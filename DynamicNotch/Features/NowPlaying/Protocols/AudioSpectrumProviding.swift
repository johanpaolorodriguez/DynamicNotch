import CoreGraphics
import Foundation

enum AudioSpectrumUpdate: Equatable, Sendable {
    case levels([CGFloat])
    case unavailable
}

protocol AudioSpectrumProviding: AnyObject {
    @MainActor
    func addConsumer(_ id: UUID, handler: @escaping @MainActor (AudioSpectrumUpdate) -> Void)

    @MainActor
    func removeConsumer(_ id: UUID)
}
