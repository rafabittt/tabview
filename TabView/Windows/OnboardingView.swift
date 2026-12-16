import AppKit
import SwiftUI

/// First run: two steps, Accessibility then Screen Recording, each with its live status.
struct OnboardingView: View {
    @ObservedObject var permissions = Permissions.shared
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage ?? NSImage())
                    .resizable()
                    .frame(width: 56, height: 56)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome to TabView")
                        .font(.title2.weight(.semibold))
                    Text("Point at an app in the Dock to see its windows. Click one to bring it forward.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(spacing: 10) {
                StepCard(number: 1, title: String(localized: "Allow Accessibility"),
                         detail: String(localized: "Lets TabView notice which Dock icon you are pointing at, list that app's windows and bring the one you pick to the front. TabView starts working the moment you allow it."),
                         granted: permissions.accessibility, buttonTitle: String(localized: "Open System Settings"),
                         action: permissions.requestAccessibility)
                StepCard(number: 2, title: String(localized: "Allow Screen Recording"),
                         detail: String(localized: "Lets TabView take small pictures of your windows for the previews. Nothing is saved to disk or sent anywhere. Without it you get a list of window titles instead."),
                         granted: permissions.screenRecording, buttonTitle: String(localized: "Open System Settings"),
                         action: permissions.requestScreenRecording,
                         note: permissions.screenRecording ? nil : String(localized: "After allowing it, macOS may ask to quit and reopen TabView."),
                         secondary: permissions.screenRecording ? nil : (String(localized: "Reopen TabView"), Permissions.relaunch))
                    .opacity(permissions.accessibility ? 1 : 0.55)
            }

            HStack {
                Text("You can change this later in System Settings › Privacy & Security.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(permissions.accessibility ? "Done" : "Later", action: onDone)
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
            }
        }
        .padding(24)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct StepCard: View {
    let number: Int
    let title: String
    let detail: String
    let granted: Bool
    let buttonTitle: String
    let action: () -> Void
    var note: String?
    var secondary: (String, () -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(granted ? Color.green.opacity(0.18) : Color.accentColor.opacity(0.14))
                if granted {
                    Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.green)
                } else {
                    Text("\(number)").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.accentColor)
                }
            }
            .frame(width: 28, height: 28)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title).font(.headline)
                    Spacer()
                    StatusPill(granted: granted)
                }
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if !granted {
                    HStack(spacing: 10) {
                        Button(buttonTitle, action: action)
                        if let secondary {
                            Button(secondary.0, action: secondary.1)
                                .buttonStyle(.link)
                        }
                    }
                    .padding(.top, 2)
                    if let note {
                        Text(note).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(localized: "Step \(number): \(title)"))
    }
}

private struct StatusPill: View {
    let granted: Bool

    var body: some View {
        Text(granted ? "Allowed" : "Not yet")
            .font(.caption.weight(.medium))
            .foregroundStyle(granted ? Color.green : Color.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Capsule().fill(granted ? Color.green.opacity(0.14) : Color.primary.opacity(0.07)))
    }
}
