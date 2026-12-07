//
//  ExternalActivityService.swift
//  DynamicNotch
//
//  Lets other apps and scripts put content in the notch, through either:
//
//    open -g "dynamicnotch://activity?id=build&title=Build&value=42%25&progress=0.42&tint=blue&icon=hammer.fill"
//    open -g "dynamicnotch://activity?id=ctx&app=com.t3tools.t3code&title=Context&value=14%25&progress=0.14"
//    open -g "dynamicnotch://alert?id=build&title=Build%20done&value=OK&tint=green"
//    open -g "dynamicnotch://end?id=build"
//
//  or a distributed notification named `com.dynamicnotch.external` whose userInfo holds the same keys
//  plus `action` (activity | alert | end). Keys: id (required), title, value, detail, icon (SF Symbol),
//  app (bundle id, name or path; its icon replaces `icon`), tint (color name or hex), progress (0...1),
//  priority (activities), duration (alerts, seconds).
//

internal import AppKit

@MainActor
final class ExternalActivityService {
    static let notificationName = Notification.Name("com.dynamicnotch.external")

    private let notchViewModel: NotchViewModel
    private var observer: NSObjectProtocol?

    init(notchViewModel: NotchViewModel) {
        self.notchViewModel = notchViewModel
    }

    func start() {
        guard observer == nil else { return }
        observer = DistributedNotificationCenter.default().addObserver(
            forName: Self.notificationName,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            var fields: [String: String] = [:]
            for (key, value) in notification.userInfo ?? [:] {
                guard let key = key as? String else { continue }
                fields[key] = (value as? String) ?? "\(value)"
            }
            MainActor.assumeIsolated {
                guard let payload = ExternalActivityPayload(fields: fields) else { return }
                self?.handle(payload)
            }
        }
    }

    func stop() {
        if let observer {
            DistributedNotificationCenter.default().removeObserver(observer)
        }
        observer = nil
    }

    /// Returns false when the URL isn't a dynamicnotch:// request.
    @discardableResult
    func handle(url: URL) -> Bool {
        guard let payload = ExternalActivityPayload(url: url) else { return false }
        handle(payload)
        return true
    }

    func handle(_ payload: ExternalActivityPayload) {
        switch payload.action {
        case .activity:
            notchViewModel.send(.showLiveActivity(ExternalActivityNotchContent(payload: payload)))
        case .alert:
            notchViewModel.send(.showTemporaryNotification(
                ExternalAlertNotchContent(payload: payload),
                duration: payload.duration
            ))
        case .end:
            notchViewModel.send(.hideLiveActivity(id: payload.contentID))
        }
    }
}
