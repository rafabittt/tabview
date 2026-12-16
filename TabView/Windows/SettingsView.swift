import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// TabView's single settings pane.
struct SettingsView: View {
    @ObservedObject var prefs = Preferences.shared
    @ObservedObject var permissions = Permissions.shared
    @State private var openAtLogin = LaunchAtLogin.isEnabled

    var body: some View {
        Form {
            Section {
                Toggle("Open at login", isOn: $openAtLogin)
                    .onChange(of: openAtLogin) { _, wanted in
                        let result = LaunchAtLogin.set(wanted)
                        if result != wanted { openAtLogin = result }
                    }
                Toggle("Pause previews", isOn: $prefs.isPaused)
            }

            Section("Previews") {
                LabeledContent {
                    Slider(value: delayBinding, in: 0...1000, step: 50) {
                        EmptyView()
                    } minimumValueLabel: {
                        Text("0").font(.caption).foregroundStyle(.secondary)
                    } maximumValueLabel: {
                        Text("1 s").font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(width: 200)
                } label: {
                    Text("Hover delay")
                    Text(prefs.hoverDelayMilliseconds == 0 ? "Opens at once" : "\(prefs.hoverDelayMilliseconds) ms before the first preview")
                }

                Picker("Thumbnail size", selection: $prefs.thumbnailSize) {
                    ForEach(ThumbnailSize.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)

                Stepper(value: $prefs.maxVisibleThumbnails, in: PanelMetrics.visibleItemRange) {
                    Text("Show up to \(prefs.maxVisibleThumbnails) before scrolling")
                }

                Toggle(isOn: $prefs.keyboardControl) {
                    Text("Arrow keys, Return and Esc")
                    Text("While a preview is open. Your app keeps the keyboard focus.")
                }
            }

            Section {
                if prefs.exclusions.bundleIDs.isEmpty {
                    Text("No excluded apps")
                        .foregroundStyle(.secondary)
                }
                ForEach(prefs.exclusions.bundleIDs, id: \.self) { id in
                    ExcludedAppRow(bundleID: id) { prefs.exclusions.remove(id) }
                }
            } header: {
                HStack {
                    Text("Never preview")
                    Spacer()
                    AddExclusionMenu(prefs: prefs)
                }
            }

            Section("Permissions") {
                PermissionRow(title: String(localized: "Accessibility"), detail: String(localized: "Required to see the Dock and bring windows forward."),
                              granted: permissions.accessibility) { permissions.requestAccessibility() }
                PermissionRow(title: String(localized: "Screen Recording"), detail: String(localized: "For thumbnails. Without it you see window titles."),
                              granted: permissions.screenRecording) { permissions.requestScreenRecording() }
            }

            Section("Updates") {
                UpdatesRow()
            }

            Section {
                HStack {
                    AuthorSignature()
                    Spacer()
                    Text("Version \(Bundle.main.shortVersion) · Free and open source")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var delayBinding: Binding<Double> {
        Binding(get: { Double(prefs.hoverDelayMilliseconds) },
                set: { prefs.hoverDelayMilliseconds = Int($0.rounded()) })
    }
}

private struct ExcludedAppRow: View {
    let bundleID: String
    let remove: () -> Void

    var body: some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        HStack(spacing: 8) {
            Image(nsImage: url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSImage(named: NSImage.applicationIconName) ?? NSImage())
                .resizable()
                .frame(width: 18, height: 18)
            VStack(alignment: .leading, spacing: 0) {
                Text(url.map { FileManager.default.displayName(atPath: $0.path) } ?? bundleID)
                if url == nil { Text("Not installed").font(.caption).foregroundStyle(.secondary) }
            }
            Spacer()
            Button(action: remove) {
                Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Remove from the list")
            .accessibilityLabel("Remove \(bundleID)")
        }
    }
}

private struct AddExclusionMenu: View {
    @ObservedObject var prefs: Preferences

    var body: some View {
        Menu("Add App") {
            let running = NSWorkspace.shared.runningApplications
                .filter { $0.activationPolicy == .regular && !prefs.exclusions.contains($0.bundleIdentifier) }
                .sorted { ($0.localizedName ?? "") .localizedStandardCompare($1.localizedName ?? "") == .orderedAscending }
            ForEach(running, id: \.processIdentifier) { app in
                Button(app.localizedName ?? app.bundleIdentifier ?? String(localized: "App")) {
                    if let id = app.bundleIdentifier { prefs.exclusions.insert(id) }
                }
            }
            Divider()
            Button("Choose…") { chooseApp() }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .font(.callout)
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        panel.prompt = String(localized: "Exclude")
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier { prefs.exclusions.insert(id) }
        }
    }
}

struct PermissionRow: View {
    let title: String
    let detail: String
    let granted: Bool
    let open: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(granted ? Color.green : Color.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if granted {
                Text("Allowed").font(.callout).foregroundStyle(.secondary)
            } else {
                Button("Open System Settings", action: open)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(granted ? "Allowed" : "Not allowed")
    }
}

/// "Check for updates automatically" and "Check Now", mirroring Sparkle's own setting.
private struct UpdatesRow: View {
    @ObservedObject var updates = Updates.shared

    var body: some View {
        Toggle(isOn: Binding(get: { updates.automaticallyChecks }, set: { updates.automaticallyChecks = $0 })) {
            Text("Check for updates automatically")
            Text("Once a day. Updates are signed and notarized releases from GitHub.")
        }
        HStack {
            if let version = updates.notice.version {
                Text("TabView \(version) is available.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Check for Updates…") { updates.checkForUpdates() }
        }
    }
}

/// Who makes TabView, linking to the developer's GitHub profile.
struct AuthorSignature: View {
    var body: some View {
        Link(destination: Developer.profile) {
            Text("TabView · by **rafabittt**")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .buttonStyle(.plain)
        .help("github.com/rafabittt")
        .accessibilityHint(Text("Opens the developer's GitHub profile"))
    }
}

extension Bundle {
    var shortVersion: String {
        (infoDictionary?["CFBundleShortVersionString"] as? String) ?? "0.1.0"
    }
}
