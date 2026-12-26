import AVFoundation
import Cocoa
import ServiceManagement

enum MicrophoneState {
    case notAsked, denied, noDevice, ready
}

@MainActor
final class AppSettings: ObservableObject {
    @Published var microphone: MicrophoneState = .notAsked
    @Published var folder: URL
    @Published var folderError: String?
    @Published var launchAtLogin = false
    @Published var loginNeedsApproval = false
    @Published var loginError: String?
    @Published var setupCompleted: Bool {
        didSet { defaults.set(setupCompleted, forKey: "setupCompleted") }
    }

    private let defaults = UserDefaults.standard

    init() {
        setupCompleted = defaults.bool(forKey: "setupCompleted")
        if let path = defaults.string(forKey: "folder") {
            folder = URL(fileURLWithPath: path, isDirectory: true)
        } else {
            folder = FileManager.default.urls(for: .musicDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("SpaceRecorder", isDirectory: true)
        }
        refresh()
    }

    /// Permissions and login items can change in System Settings at any time.
    func refresh() {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .notDetermined: microphone = .notAsked
        case .authorized: microphone = AVCaptureDevice.default(for: .audio) == nil ? .noDevice : .ready
        default: microphone = .denied
        }
        let status = SMAppService.mainApp.status
        launchAtLogin = status == .enabled || status == .requiresApproval
        loginNeedsApproval = status == .requiresApproval
    }

    func requestMicrophone() {
        AVCaptureDevice.requestAccess(for: .audio) { _ in
            Task { @MainActor in self.refresh() }
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        loginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            loginError = error.localizedDescription
        }
        refresh()
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Choose"
        panel.message = "Choose where recordings are saved."
        panel.directoryURL = folder
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard FileManager.default.isWritableFile(atPath: url.path) else {
            folderError = "Can’t save to “\(url.lastPathComponent)”. Choose another folder."
            return
        }
        folderError = nil
        folder = url
        defaults.set(url.path, forKey: "folder")
    }

    func openFolder() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(folder)
    }

    func openMicrophoneSettings() {
        let link = "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone"
        NSWorkspace.shared.open(URL(string: link)!)
    }
}
