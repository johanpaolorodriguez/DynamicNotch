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
//  priority (activities), duration (alerts, seconds; `inf` keeps the alert until clicked or swiped away),
//  open (URL, path or app, opened on click), run (shell command run on click; distributed notification
//  only), satellites (running|done|failed, one dot each), items (JSON array of rows), compact (compact-side
//  text when it differs from value, e.g. "Done" or "3/6"), button (label of the one filled capsule in the
//  body, e.g. Retry or Pin), buttonOpen (what it opens) and buttonRun (what it runs; distributed
//  notification only). With open or run set, a click runs the action instead of expanding, and dismisses
//  an alert. The old `header` key is still parsed but no longer drawn.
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
                guard let payload = ExternalActivityPayload(fields: fields, allowsRun: true) else { return }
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

    /// Runs the click action of `payload`: `run` first, then `open`.
    @MainActor
    static func performClickAction(of payload: ExternalActivityPayload) {
        perform(run: payload.run, open: payload.open)
    }

    /// Runs `run` (zsh -lc), then opens `target`: a URL, a file or folder path, or an app.
    @MainActor
    static func perform(run: String, open target: String) {
        if !run.isEmpty {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-lc", run]
            process.standardInput = FileHandle.nullDevice
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try? process.run()
        }
        guard !target.isEmpty else { return }
        let workspace = NSWorkspace.shared
        if target.contains("://"), let url = URL(string: target) {
            workspace.open(url)
        } else if target.hasPrefix("/") || target.hasPrefix("~") {
            let path = (target as NSString).expandingTildeInPath
            if path.hasSuffix(".app") {
                workspace.openApplication(at: URL(fileURLWithPath: path), configuration: .init(), completionHandler: nil)
            } else {
                workspace.open(URL(fileURLWithPath: path))
            }
        } else if ApplicationActivator.shared.openOrActivate(bundleIdentifier: target) {
            return
        } else if let app = workspace.runningApplications.first(where: {
            $0.localizedName?.caseInsensitiveCompare(target) == .orderedSame
        }) {
            ApplicationActivator.shared.openOrActivate(application: app)
        } else if let path = workspace.fullPath(forApplication: target) {
            workspace.openApplication(at: URL(fileURLWithPath: path), configuration: .init(), completionHandler: nil)
        }
    }
}
