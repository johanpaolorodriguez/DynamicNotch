import Foundation

final class InactiveAudioSpectrumService: AudioSpectrumProviding {
    @MainActor
    func addConsumer(_ id: UUID, handler: @escaping @MainActor (AudioSpectrumUpdate) -> Void) {
        handler(.unavailable)
    }

    @MainActor
    func removeConsumer(_ id: UUID) {}
}
