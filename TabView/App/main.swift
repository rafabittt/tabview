import AppKit

let app = NSApplication.shared

// Developer option: `TabView --render-samples <folder>` draws the panel, Settings and
// onboarding with made-up content into PNG files, then quits. No real windows are read.
if let flag = CommandLine.arguments.firstIndex(of: "--render-samples"), CommandLine.arguments.count > flag + 1 {
    app.setActivationPolicy(.accessory)
    SampleRenderer.render(into: URL(fileURLWithPath: CommandLine.arguments[flag + 1]))
    exit(0)
}

// Developer option: see WindowProbe.
if CommandLine.arguments.contains("--probe-windows") {
    app.setActivationPolicy(.accessory)
    Task {
        await WindowProbe.run(arguments: CommandLine.arguments)
        exit(0)
    }
    app.run()
}

let delegate = AppDelegate()
app.delegate = delegate
app.run()
