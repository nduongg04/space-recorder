import AVFoundation
import Cocoa
import Combine
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private let settings = AppSettings()
    private let recorder = Recorder()
    private var statusItem: NSStatusItem!
    private var setupWindow: NSWindow?
    private var subscriptions = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = makeMainMenu()
        setUpStatusItem()
        recorder.onError = { [weak self] in self?.showError($0) }
        observeChanges()
        if !settings.setupCompleted { showSetup() }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        settings.refresh()
    }

    /// Opening the app again from Finder is the only way back in if the menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSetup()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        recorder.stop()
    }

    // MARK: - Status item

    private func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.imagePosition = .imageLeading
        button.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    private func observeChanges() {
        recorder.$isRecording.removeDuplicates().sink { [weak self] in
            self?.updateIcon(recording: $0)
        }.store(in: &subscriptions)

        recorder.$isRecording.combineLatest(recorder.$elapsed)
            .map { $0 ? " " + formatTime($1) : "" }
            .removeDuplicates()
            .sink { [weak self] in self?.statusItem.button?.title = $0 }
            .store(in: &subscriptions)

        for name in [AVCaptureDevice.wasConnectedNotification, AVCaptureDevice.wasDisconnectedNotification] {
            NotificationCenter.default.publisher(for: name)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.settings.refresh() }
                .store(in: &subscriptions)
        }
    }

    private func updateIcon(recording: Bool) {
        var image = NSImage(
            systemSymbolName: recording ? "record.circle.fill" : "waveform",
            accessibilityDescription: recording ? "Space Recorder, recording" : "Space Recorder")
        if recording {
            image = image?.withSymbolConfiguration(.init(paletteColors: [.systemRed]))
        }
        image?.isTemplate = !recording
        statusItem.button?.image = image
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        settings.refresh()
        menu.removeAllItems()

        let record = add(
            to: menu, recorder.isRecording ? "Stop Recording" : "Start Recording",
            symbol: recorder.isRecording ? "stop.circle" : "record.circle",
            action: #selector(toggleRecording), key: " ")
        record.keyEquivalentModifierMask = []

        menu.addItem(.separator())
        addRecordings(to: menu)

        menu.addItem(.separator())
        add(to: menu, "Settings…", symbol: "gearshape", action: #selector(showSetup), key: ",")
        add(to: menu, "Quit", symbol: "xmark", action: #selector(quit), key: "q")
    }

    private func addRecordings(to menu: NSMenu) {
        let recent = RecordingFile.recent(in: settings.folder, limit: 5, excluding: recorder.currentURL)
        let header = NSMenuItem(title: recent.isEmpty ? "No Recordings Yet" : "Recent", action: nil, keyEquivalent: "")
        if #available(macOS 14, *) {
            menu.addItem(.sectionHeader(title: header.title))
        } else {
            menu.addItem(header)
        }
        for recording in recent {
            let submenu = NSMenu()
            for (title, symbol, action) in [
                ("Play", "play", #selector(play)),
                ("Show in Finder", "folder", #selector(showInFinder)),
                ("Move to Trash", "trash", #selector(moveToTrash)),
            ] {
                add(to: submenu, title, symbol: symbol, action: action).representedObject = recording.url
            }
            let item = add(to: menu, recording.title, symbol: "waveform", action: nil)
            item.submenu = submenu
        }
        add(to: menu, "Open Recordings Folder", symbol: "folder", action: #selector(openRecordings), key: "o")
    }

    @discardableResult
    private func add(
        to menu: NSMenu, _ title: String, symbol: String, action: Selector?, key: String = ""
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.image = menuIcon(symbol)
        menu.addItem(item)
        return item
    }

    /// Recent macOS versions leave out plain SF Symbol images in menus, so draw the symbol into a normal image.
    private func menuIcon(_ symbol: String) -> NSImage? {
        guard let source = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .regular)) else { return nil }
        let canvas = NSSize(width: 18, height: 16)
        let image = NSImage(size: canvas, flipped: false) { _ in
            source.draw(in: NSRect(
                x: (canvas.width - source.size.width) / 2, y: (canvas.height - source.size.height) / 2,
                width: source.size.width, height: source.size.height))
            return true
        }
        image.isTemplate = true
        return image
    }

    @objc private func openRecordings() {
        settings.openFolder()
    }

    @objc private func play(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        // The default app for .m4a is Music, which would import the file into the library.
        if let player = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.QuickTimePlayerX") {
            NSWorkspace.shared.open([url], withApplicationAt: player, configuration: NSWorkspace.OpenConfiguration())
        } else {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func showInFinder(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc private func moveToTrash(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        do {
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
        } catch {
            showError("Couldn’t move the recording to the Trash. \(error.localizedDescription)")
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    @objc private func toggleRecording() {
        if recorder.isRecording {
            recorder.stop()
            return
        }
        settings.refresh()
        if settings.microphone == .ready {
            recorder.start(in: settings.folder)
        } else {
            showSetup()
        }
    }

    private func showError(_ message: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Space Recorder"
        alert.informativeText = message
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    // MARK: - Setup window

    @objc private func showSetup() {
        settings.refresh()
        if setupWindow == nil {
            let host = NSHostingController(rootView: SetupView(settings: settings) { [weak self] in
                self?.finishSetup()
            })
            let window = NSWindow(contentViewController: host)
            window.title = "Space Recorder"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.setContentSize(host.view.fittingSize)
            window.center()
            setupWindow = window
        }
        // A Dock icon makes the window easy to find again after a trip to System Settings.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        setupWindow?.makeKeyAndOrderFront(nil)
    }

    private func finishSetup() {
        let firstRun = !settings.setupCompleted
        setupWindow?.close()
        guard firstRun, settings.microphone == .ready else { return }
        // Let the Dock icon go away first, or the menu may close again.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.statusItem.button?.performClick(nil)
        }
    }

    func windowWillClose(_ notification: Notification) {
        settings.setupCompleted = true
        setupWindow = nil
        NSApp.setActivationPolicy(.accessory)
    }

    private func makeMainMenu() -> NSMenu {
        let main = NSMenu()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Space Recorder", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Space Recorder", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = appMenu
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        main.addItem(withTitle: "Window", action: nil, keyEquivalent: "").submenu = windowMenu
        return main
    }
}
