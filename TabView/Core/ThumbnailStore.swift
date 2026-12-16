import AppKit
import ScreenCaptureKit

/// Takes and keeps small pictures of windows.
///
/// Pictures come from ScreenCaptureKit's one-shot screenshot API, requested at thumbnail size,
/// never as a video stream. They are kept in memory only (about 50 MB at most) and cleared
/// when the Space changes or the Mac wakes. Minimized windows can't be captured, so they
/// show their last picture if there is one.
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

    /// Captures `windows` (number and frame in points) fitted into `box` points, calling
    /// `deliver` on the main thread for each picture as it arrives. A new call cancels the last one.
    func capture(_ windows: [(number: CGWindowID, frame: CGRect)], box: CGSize, scale: CGFloat,
                 deliver: @escaping @MainActor (CGWindowID, CGImage) -> Void) {
        cancel()
        guard !windows.isEmpty, CGPreflightScreenCaptureAccess() else { return }
        running = Task.detached(priority: .userInitiated) { [weak self] in
            guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false) else {
                return
            }
            let available = Dictionary(content.windows.map { ($0.windowID, $0) }, uniquingKeysWith: { first, _ in first })
            await withTaskGroup(of: Void.self) { group in
                for window in windows {
                    guard let scWindow = available[window.number] else { continue }
                    group.addTask {
                        guard !Task.isCancelled,
                              let image = await Self.shoot(scWindow, frame: window.frame, box: box, scale: scale),
                              !Task.isCancelled else { return }
                        self?.store(image, for: window.number)
                        await deliver(window.number, image)
                    }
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
