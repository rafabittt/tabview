import AppKit
import Combine

/// Ties it all together: Dock hover in, panel on screen, window actions out.
final class PreviewController {
    private let prefs = Preferences.shared
    private let permissions = Permissions.shared
    private let watcher = DockWatcher()
    private let model = PreviewModel()
    private lazy var panel = PreviewPanel(model: model)
    private var machine = HoverMachine<String>()
    private let keyboard = KeyboardTap()
    private let listQueue = DispatchQueue(label: "io.github.rafabittt.tabview.windows", qos: .userInitiated)

    /// The latest application icon under the pointer.
    private var hoveredIcon: DockIcon?
    /// What the panel is showing.
    private var shownIcon: DockIcon?
    private var shownApp: NSRunningApplication?
    private var shownEdge: DockEdge = .bottom
    private var shownIconRect: CGRect = .zero

    private var generation = 0
    private var ticker: Timer?
    private var refreshWork: DispatchWorkItem?
    private var windowObserver: AppWindowObserver?
    private var observedPID: pid_t?
    private var keyboardInUse = false
    private var monitors: [Any] = []
    private var tokens: [NSObjectProtocol] = []
    private var subscriptions: Set<AnyCancellable> = []

    private static let gap: CGFloat = 10
    private static let margin: CGFloat = 8


    init() {
        model.onChoose = { [weak self] in self?.choose($0) }
        model.onClose = { [weak self] in self?.close($0) }
        model.onMinimize = { [weak self] in self?.minimize($0) }
        watcher.onHover = { [weak self] in self?.dockHovered($0) }
        keyboard.handler = { [weak self] in self?.handleKey($0) ?? false }
    }

    func start() {
        installMonitors()
        observeWorkspace()

        permissions.$accessibility
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] trusted in self?.accessibilityChanged(trusted) }
            .store(in: &subscriptions)

        prefs.$isPaused
            .removeDuplicates()
            .sink { [weak self] paused in if paused { self?.dismiss() } }
            .store(in: &subscriptions)
    }

    private func accessibilityChanged(_ trusted: Bool) {
        if trusted {
            watcher.start()
        } else {
            watcher.stop()
            dismiss()
        }
    }

    // MARK: Hover

    private func dockHovered(_ icon: DockIcon?) {
        guard !prefs.isPaused else { return }
        var key: String?
        if let icon, icon.isRunning, let app = DockWatcher.runningApp(for: icon),
           !prefs.exclusions.contains(app.bundleIdentifier) {
            hoveredIcon = icon
            key = icon.key
        }
        machine.openDelay = Double(prefs.hoverDelayMilliseconds) / 1000
        apply(machine.dockHover(key, now: Self.now))
        updateTicker()
    }

    private static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    private func apply(_ effect: HoverMachine<String>.Effect) {
        switch effect {
        case .none: break
        case .show(let key):
            guard let icon = hoveredIcon, icon.key == key else { return }
            show(icon, refreshing: false)
        case .hide:
            hidePanel()
        }
    }

    /// Runs only while something is pending or showing; TabView does no work when idle.
    private func updateTicker() {
        if machine.phase == .idle {
            ticker?.invalidate()
            ticker = nil
        } else if ticker == nil {
            let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.tick() }
            RunLoop.main.add(timer, forMode: .common)
            ticker = timer
        }
    }

    private func tick() {
        let now = Self.now
        let inside = panel.isVisible && PanelPlacement.keepsPanelOpen(pointer: NSEvent.mouseLocation, iconRect: shownIconRect,
                                                                      panelFrame: panel.frame, edge: shownEdge)
        apply(machine.pointer(inPanel: inside, now: now))
        apply(machine.tick(now: now))
        updateTicker()
    }

    /// Closes the preview now (click elsewhere, Esc, pause, Space change).
    func dismiss() {
        apply(machine.dismiss())
        updateTicker()
    }

    // MARK: Showing

    private func show(_ icon: DockIcon, refreshing: Bool) {
        guard let app = DockWatcher.runningApp(for: icon), !app.isTerminated else {
            hidePanel()
            return
        }
        generation += 1
        let token = generation
        if !refreshing {
            permissions.refresh()
            keyboardInUse = false
        }
        let name = app.localizedName ?? icon.title
        let pid = app.processIdentifier
        listQueue.async { [weak self] in
            let windows = WindowCatalog.windows(of: pid, appName: name)
            DispatchQueue.main.async {
                guard let self, token == self.generation, self.machine.shownItem == icon.key else { return }
                self.display(windows, of: app, icon: icon, refreshing: refreshing)
            }
        }
    }

    private func display(_ windows: [WindowEntry], of app: NSRunningApplication, icon: DockIcon, refreshing: Bool) {
        guard !windows.isEmpty, let primary = NSScreen.screens.first else {
            // Running but no windows to show (or all on other Spaces): no panel.
            panel.dismiss(animated: false)
            stopObservingApp()
            keyboard.disable()
            return
        }

        let iconRect = ScreenCoordinates.appKitRect(fromAccessibility: icon.frame, primaryScreenHeight: primary.frame.height)
        let screens = NSScreen.screens
        let screen = PanelPlacement.screenIndex(for: iconRect, screens: screens.map(\.frame)).map { screens[$0] } ?? primary
        let dockFrame = watcher.listFrame.map {
            ScreenCoordinates.appKitRect(fromAccessibility: $0, primaryScreenHeight: primary.frame.height)
        }
        let orientation = UserDefaults(suiteName: DockWatcher.dockBundleID)?.string(forKey: "orientation")
        let edge = PanelPlacement.dockEdge(dockFrame: dockFrame, iconRect: iconRect, screenFrame: screen.frame,
                                           preference: orientation)
        let visible = screen.visibleFrame
        let room: CGSize
        switch edge {
        case .bottom:
            room = CGSize(width: visible.width - 2 * Self.margin,
                          height: visible.maxY - (max(iconRect.maxY, visible.minY) + Self.gap) - Self.margin)
        case .left:
            room = CGSize(width: visible.maxX - (iconRect.maxX + Self.gap) - Self.margin,
                          height: visible.height - 2 * Self.margin)
        case .right:
            room = CGSize(width: iconRect.minX - Self.gap - visible.minX - Self.margin,
                          height: visible.height - 2 * Self.margin)
        }

        let style: PanelStyle = permissions.screenRecording ? .cards(prefs.thumbnailSize) : .list
        guard let layout = PanelLayout.make(count: windows.count, style: style, edge: edge,
                                            maxVisible: prefs.maxVisibleThumbnails, available: room) else { return }

        let sameApp = shownApp?.processIdentifier == app.processIdentifier && refreshing
        model.appName = app.localizedName ?? icon.title
        model.appIcon = app.icon ?? NSImage(named: NSImage.applicationIconName) ?? NSImage()
        model.style = style
        model.layout = layout
        var images: [Int: CGImage] = sameApp ? model.images.filter { key, _ in windows.contains { $0.id == key } } : [:]
        for window in windows {
            if let number = window.windowNumber, images[window.id] == nil, let cached = ThumbnailStore.shared.cached(number) {
                images[window.id] = cached
            }
        }
        model.images = images
        model.windows = windows
        if !sameApp {
            model.hoveredID = nil
            model.highlightedID = nil
        } else if let id = model.highlightedID, !windows.contains(where: { $0.id == id }) {
            model.highlightedID = nil
        }

        shownIcon = icon
        shownApp = app
        shownEdge = edge
        shownIconRect = iconRect
        let origin = PanelPlacement.origin(panelSize: layout.size, iconRect: iconRect, edge: edge,
                                           visibleFrame: visible, gap: Self.gap, margin: Self.margin)
        panel.present(frame: NSRect(origin: origin, size: layout.size))

        observeApp(app.processIdentifier, windows: windows)
        if prefs.keyboardControl { keyboard.enable() } else { keyboard.disable() }

        if case .cards(let size) = style {
            let shownToken = generation
            let targets = windows.compactMap { window in
                window.windowNumber.map { (number: $0, frame: window.frame, offScreen: window.isMinimized || window.isOnOtherSpace) }
            }
            ThumbnailStore.shared.capture(targets, box: size.box, scale: screen.backingScaleFactor) { [weak self] number, image in
                guard let self, self.generation == shownToken else { return }
                if let entry = self.model.windows.first(where: { $0.windowNumber == number }) {
                    self.model.images[entry.id] = image
                }
            }
        } else {
            ThumbnailStore.shared.cancel()
        }
    }

    private func hidePanel() {
        generation += 1
        panel.dismiss()
        ThumbnailStore.shared.cancel()
        stopObservingApp()
        keyboard.disable()
        refreshWork?.cancel()
        model.hoveredID = nil
        model.highlightedID = nil
        shownIcon = nil
        shownApp = nil
    }

    // MARK: Keeping the panel current

    private func observeApp(_ pid: pid_t, windows: [WindowEntry]) {
        if observedPID != pid {
            stopObservingApp()
            windowObserver = AppWindowObserver(pid: pid) { [weak self] in self?.scheduleRefresh(after: 0.15) }
            observedPID = pid
        }
        windowObserver?.watch(windows.map(\.element))
    }

    private func stopObservingApp() {
        windowObserver?.invalidate()
        windowObserver = nil
        observedPID = nil
    }

    private func scheduleRefresh(after delay: TimeInterval) {
        refreshWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, let icon = self.shownIcon, self.machine.shownItem == icon.key else { return }
            self.show(icon, refreshing: true)
        }
        refreshWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // MARK: Actions

    private func choose(_ window: WindowEntry) {
        guard let app = shownApp else { return }
        dismiss()
        WindowActions.focus(window, of: app)
    }

    private func close(_ window: WindowEntry) {
        WindowActions.close(window)
        scheduleRefresh(after: 0.35)
    }

    private func minimize(_ window: WindowEntry) {
        WindowActions.minimize(window)
        scheduleRefresh(after: 0.6)
    }

    private func handleKey(_ key: PanelKey) -> Bool {
        guard panel.isVisible, prefs.keyboardControl, !model.windows.isEmpty else { return false }
        switch key {
        case .previous:
            keyboardInUse = true
            model.moveHighlight(by: -1)
        case .next:
            keyboardInUse = true
            model.moveHighlight(by: 1)
        case .choose:
            // Return only belongs to the panel once the arrows have been used in it;
            // otherwise it goes to the app you are typing in.
            guard keyboardInUse, let window = model.entry(model.highlightedID) else { return false }
            choose(window)
        case .dismiss:
            dismiss()
        }
        return true
    }

    // MARK: Events

    private func installMonitors() {
        // A click anywhere else (including on the Dock icon itself) closes the preview.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown], handler: { [weak self] _ in
            guard let self, self.machine.phase != .idle else { return }
            self.dismiss()
        }) { monitors.append(global) }

        if let local = NSEvent.addLocalMonitorForEvents(matching: [.otherMouseUp, .scrollWheel], handler: { [weak self] event in
            guard let self, event.window === self.panel else { return event }
            switch event.type {
            case .otherMouseUp where event.buttonNumber == 2:
                // Middle-click closes the window under the pointer.
                if let window = self.model.entry(self.model.hoveredID) {
                    self.close(window)
                    return nil
                }
                return event
            case .scrollWheel:
                return self.horizontalScroll(from: event)
            default:
                return event
            }
        }) { monitors.append(local) }
    }

    /// A mouse wheel only scrolls up and down; in a row of thumbnails, turn that into left and right.
    private func horizontalScroll(from event: NSEvent) -> NSEvent {
        guard model.layout?.horizontal == true, model.layout?.scrolls == true, !event.hasPreciseScrollingDeltas,
              event.scrollingDeltaX == 0, let copy = event.cgEvent?.copy() else { return event }
        copy.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: copy.getIntegerValueField(.scrollWheelEventDeltaAxis1))
        copy.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: 0)
        copy.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: copy.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1))
        copy.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: 0)
        copy.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: copy.getDoubleValueField(.scrollWheelEventPointDeltaAxis1))
        copy.setDoubleValueField(.scrollWheelEventPointDeltaAxis1, value: 0)
        return NSEvent(cgEvent: copy) ?? event
    }

    private var rememberWork: DispatchWorkItem?

    /// Waits for the desktop switch animation to end, then takes the pictures.
    private func scheduleRememberVisible(after delay: TimeInterval = 0.8) {
        rememberWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.permissions.screenRecording, !self.prefs.isPaused else { return }
            let scale = NSScreen.main?.backingScaleFactor ?? 2
            ThumbnailStore.shared.rememberVisible(box: self.prefs.thumbnailSize.box, scale: scale)
        }
        rememberWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func observeWorkspace() {
        scheduleRememberVisible(after: 2)
        let center = NSWorkspace.shared.notificationCenter
        let clearAndClose: (Notification) -> Void = { [weak self] _ in
            ThumbnailStore.shared.clear()
            self?.dismiss()
        }
        // A new desktop on screen: close the panel and remember its windows' pictures, so
        // they still have one when shown from another desktop.
        tokens.append(center.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.dismiss()
            self?.scheduleRememberVisible()
        })
        tokens.append(center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: clearAndClose))
        tokens.append(center.addObserver(forName: NSWorkspace.sessionDidResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.dismiss()
        })
        tokens.append(center.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let self, let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.processIdentifier == self.shownApp?.processIdentifier else { return }
            self.dismiss()
        })
        tokens.append(NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            self?.dismiss()
        })
    }
}
