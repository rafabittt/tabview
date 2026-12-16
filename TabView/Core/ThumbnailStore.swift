import AppKit
import ScreenCaptureKit

/// Takes and keeps small pictures of windows.
///
/// Pictures come from ScreenCaptureKit's one-shot screenshot API, requested at thumbnail size,
/// never as a video stream. They are kept in memory only (about 50 MB at most) and cleared
/// when the Mac wakes. ScreenCaptureKit can't capture minimized windows or windows on other
/// desktops, so those come from `WindowServerCapture` (the window server's last drawn picture).
/// When that isn't available they show their last picture if there is one; `rememberVisible`
/// takes those pictures ahead of time, each time a desktop comes on screen.
final class ThumbnailStore {
    static let shared = ThumbnailStore()

    private final class Box {
        let image: CGImage
        init(_ image: CGImage) { self.image = image }
    }

    private let cache: NSCache<NSNumber, Box> = {
        let cache = NSCache<NSNumber, Box>()
        cache.totalCostLimit = 50 * 1024 * 1024
        return cache
    }()

    private var running: Task<Void, Never>?
    private var remembering: Task<Void, Never>?

    func cached(_ number: CGWindowID) -> CGImage? {
        cache.object(forKey: NSNumber(value: number))?.image
    }

    func store(_ image: CGImage, for number: CGWindowID) {
        cache.setObject(Box(image), forKey: NSNumber(value: number), cost: image.bytesPerRow * image.height)
    }

    func clear() {
        cache.removeAllObjects()
    }

    func cancel() {
        running?.cancel()
        running = nil
    }

    /// Captures `windows` (number, frame in points, and whether it is off screen: minimized or
    /// on another desktop) fitted into `box` points, calling `deliver` on the main thread for
    /// each picture as it arrives. A new call cancels the last one.
    func capture(_ windows: [(number: CGWindowID, frame: CGRect, offScreen: Bool)], box: CGSize, scale: CGFloat,
                 deliver: @escaping @MainActor (CGWindowID, CGImage) -> Void) {
        cancel()
        guard !windows.isEmpty, CGPreflightScreenCaptureAccess() else { return }
        running = Task.detached(priority: .userInitiated) { [weak self] in
            let needsKit = windows.contains { !$0.offScreen }
            let content = needsKit ? try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false) : nil
            let available = Dictionary((content?.windows ?? []).map { ($0.windowID, $0) }, uniquingKeysWith: { first, _ in first })
            await withTaskGroup(of: Void.self) { group in
                for window in windows {
                    group.addTask {
                        guard !Task.isCancelled else { return }
                        var image: CGImage?
                        if !window.offScreen, let scWindow = available[window.number] {
                            image = await Self.shoot(scWindow, frame: window.frame, box: box, scale: scale)
                        }
                        if image == nil {
                            image = WindowServerCapture.thumbnail(of: window.number, box: box, scale: scale)
                        }
                        guard let image, !Task.isCancelled else { return }
                        self?.store(image, for: window.number)
                        await deliver(window.number, image)
                    }
                }
            }
        }
    }

    /// Quietly takes pictures of the normal windows now on screen, so they still have one
    /// after the user moves to another desktop. A new call cancels the last one.
    func rememberVisible(box: CGSize, scale: CGFloat) {
        remembering?.cancel()
        guard CGPreflightScreenCaptureAccess() else { return }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        remembering = Task.detached(priority: .utility) { [weak self] in
            guard let content = try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true) else {
                return
            }
            let windows = content.windows.filter { window in
                window.windowLayer == 0 && window.isOnScreen && window.frame.width >= 60 && window.frame.height >= 40
                    && window.owningApplication.map { $0.processID != ownPID } ?? false
            }
            for window in windows.prefix(40) {
                guard !Task.isCancelled else { return }
                if let image = await Self.shoot(window, frame: window.frame, box: box, scale: scale), !Task.isCancelled {
                    self?.store(image, for: window.windowID)
                }
            }
        }
    }

    private static func shoot(_ window: SCWindow, frame: CGRect, box: CGSize, scale: CGFloat) async -> CGImage? {
        let source = frame.size.width > 0 && frame.size.height > 0 ? frame.size : window.frame.size
        guard source.width > 0, source.height > 0 else { return nil }
        let fit = min(box.width / source.width, box.height / source.height, 1)
        let configuration = SCStreamConfiguration()
        configuration.width = max(1, Int((source.width * fit * scale).rounded()))
        configuration.height = max(1, Int((source.height * fit * scale).rounded()))
        configuration.showsCursor = false
        configuration.ignoreShadowsSingleWindow = true
        configuration.capturesAudio = false
        let filter = SCContentFilter(desktopIndependentWindow: window)
        return try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
    }
}
