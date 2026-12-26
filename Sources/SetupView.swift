import ServiceManagement
import SwiftUI

struct SetupView: View {
    @ObservedObject var settings: AppSettings
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Form {
                Section { microphoneRow }
                Section {
                    folderRow
                    loginRow
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
            footer
        }
        .frame(width: 480)
        .fixedSize()
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
                .accessibilityHidden(true)
            Text(settings.setupCompleted ? "Space Recorder" : "Set up Space Recorder")
                .font(.title.weight(.semibold))
            Text("Click the menu bar icon and press Space to record.\nDo the same to stop.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var microphoneRow: some View {
        SetupRow(symbol: "mic.fill", title: "Microphone", detail: microphoneDetail) {
            switch settings.microphone {
            case .notAsked:
                Button("Allow…") { settings.requestMicrophone() }
                    .buttonStyle(.borderedProminent)
            case .denied:
                Button("Open System Settings") { settings.openMicrophoneSettings() }
                    .buttonStyle(.borderedProminent)
            case .noDevice:
                Button("Check Again") { settings.refresh() }
            case .ready:
                Label {
                    Text("Allowed")
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
        }
    }

    private var microphoneDetail: String {
        switch settings.microphone {
        case .notAsked: return "Required to record. Used only while you’re recording."
        case .denied: return "Access is off. Turn on Space Recorder under Privacy & Security › Microphone."
        case .noDevice: return "No microphone found. Connect one to record."
        case .ready: return "Used only while you’re recording."
        }
    }

    private var folderRow: some View {
        SetupRow(
            symbol: "folder.fill",
            title: "Save recordings to",
            detail: settings.folderError ?? (settings.folder.path as NSString).abbreviatingWithTildeInPath,
            isError: settings.folderError != nil
        ) {
            Button("Change…") { settings.chooseFolder() }
        }
    }

    private var loginRow: some View {
        SetupRow(
            symbol: "power",
            title: "Open at login",
            detail: settings.loginError
                ?? (settings.loginNeedsApproval
                    ? "Waiting for your approval in Login Items."
                    : "Keeps the recorder ready in the menu bar."),
            isError: settings.loginError != nil
        ) {
            if settings.loginNeedsApproval {
                Button("Approve…") { SMAppService.openSystemSettingsLoginItems() }
            }
            Toggle("Open at login", isOn: Binding(
                get: { settings.launchAtLogin },
                set: { settings.setLaunchAtLogin($0) }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
        }
    }

    private var footer: some View {
        HStack {
            if !settings.setupCompleted && settings.microphone != .ready {
                Button("Set Up Later", action: finish)
            }
            Spacer()
            Button(settings.setupCompleted ? "Done" : "Show Menu", action: finish)
                .keyboardShortcut(.defaultAction)
                .disabled(!settings.setupCompleted && settings.microphone != .ready)
        }
        .controlSize(.large)
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
    }
}

private struct SetupRow<Control: View>: View {
    let symbol: String
    let title: String
    let detail: String
    var isError = false
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 16))
                .foregroundStyle(.secondary)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(isError ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            control
        }
        .padding(.vertical, 4)
    }
}
