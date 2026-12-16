import AppKit
import ScreenCaptureKit

/// Developer option: `TabView --probe-windows` prints, for each app with windows, how many
/// TabView sees on this desktop and on other desktops or in full screen, and whether a
/// picture of the first window elsewhere can be taken. No titles or pictures are printed.
/// `TabView --probe-windows --focus-elsewhere <pid>` also brings that app's first window
/// elsewhere to the front.
enum WindowProbe {
    static func run(arguments: [String]) async {
        print("private lookups: windowNumber=\(WindowNumberLookup.isAvailable) otherSpaces=\(OtherSpaceWindows.isAvailable) windowServerCapture=\(WindowServerCapture.isAvailable)")
        let focusPID = arguments.firstIndex(of: "--focus-elsewhere").flatMap { index in
            arguments.indices.contains(index + 1) ? pid_t(arguments[index + 1]) : nil
        }
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
        let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        for app in apps {
            let name = app.localizedName ?? "?"
            let start = Date()
            let windows = WindowCatalog.windows(of: app.processIdentifier, appName: name)
            let took = Int(Date().timeIntervalSince(start) * 1000)
            let elsewhere = windows.filter(\.isOnOtherSpace)
            guard !windows.isEmpty else { continue }
            var picture = "-"
            if let first = elsewhere.first ?? windows.first(where: { !$0.isMinimized }), let number = first.windowNumber {
                picture = first.isOnOtherSpace ? "elsewhere:" : "here:"
                if let scWindow = content?.windows.first(where: { $0.windowID == number }) {
                    let configuration = SCStreamConfiguration()
                    configuration.width = 320
                    configuration.height = 200
                    do {
                        let image = try await SCScreenshotManager.captureImage(
                            contentFilter: SCContentFilter(desktopIndependentWindow: scWindow), configuration: configuration)
                        picture += "\(image.width)x\(image.height) \(isBlank(image) ? "blank" : "ok")"
                    } catch {
                        picture += "failed(\((error as NSError).domain) \((error as NSError).code))"
                    }
                } else {
                    picture += "not-in-SCK(content=\(content == nil ? "nil" : "\(content!.windows.count)"))"
                }
            }
            // Window server pictures of every window shown off screen (other desktop or minimized).
            var server: [String] = []
            for window in windows where window.isOnOtherSpace || window.isMinimized {
                guard let number = window.windowNumber else { continue }
                let shotStart = Date()
                let image = WindowServerCapture.thumbnail(of: number, box: CGSize(width: 280, height: 180), scale: 2)
                let kind = window.isMinimized ? "min" : "other"
                server.append("\(kind):\(image.map { "\($0.width)x\($0.height)" } ?? "none")/\(Int(Date().timeIntervalSince(shotStart) * 1000))ms")
            }
            print("pid \(app.processIdentifier) \(name): here=\(windows.count - elsewhere.count) elsewhere=\(elsewhere.count) picture=\(picture) server=[\(server.joined(separator: " "))] \(took)ms")
            if app.processIdentifier == focusPID, let target = elsewhere.first {
                WindowActions.focus(target, of: app)
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                print("focused; frontmost now pid \(NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0)")
            }
        }
    }

    private static func isBlank(_ image: CGImage) -> Bool {
        guard let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return true }
        let length = CFDataGetLength(data)
        var nonZero = 0
        var index = 0
        while index < length { if bytes[index] > 8 { nonZero += 1 }; index += 97 }
        return nonZero < 10
    }
}
