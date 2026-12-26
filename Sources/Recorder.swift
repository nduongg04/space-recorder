import AVFoundation

@MainActor
final class Recorder: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published var isRecording = false
    @Published var elapsed: TimeInterval = 0
    var onError: ((String) -> Void)?

    var currentURL: URL? { recorder?.url }

    private var recorder: AVAudioRecorder?
    private var startedAt: TimeInterval = 0
    private var timer: Timer?
    private var activity: NSObjectProtocol?

    func start(in folder: URL) {
        guard recorder == nil else { return }

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let new = try AVAudioRecorder(url: RecordingFile.newURL(in: folder), settings: settings)
            new.delegate = self
            guard new.record() else {
                onError?("Couldn’t start recording. Check your microphone and try again.")
                return
            }
            recorder = new
        } catch {
            onError?("Couldn’t save to “\(folder.lastPathComponent)”. \(error.localizedDescription)")
            return
        }

        // AVAudioRecorder.currentTime was seen stuck at 0 during a good recording, so keep our own clock.
        startedAt = ProcessInfo.processInfo.systemUptime
        elapsed = 0
        isRecording = true
        // Idle sleep would cut a long recording short.
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiated, .idleSystemSleepDisabled], reason: "Recording audio")

        let new = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.elapsed = ProcessInfo.processInfo.systemUptime - self.startedAt
            }
        }
        // .common keeps the timer running while a menu is open.
        RunLoop.main.add(new, forMode: .common)
        timer = new
    }

    func stop() {
        recorder?.stop()
    }

    nonisolated func audioRecorderDidFinishRecording(_ finished: AVAudioRecorder, successfully flag: Bool) {
        let url = finished.url
        Task { @MainActor in
            guard self.recorder?.url == url else { return }
            self.timer?.invalidate()
            self.timer = nil
            self.recorder = nil
            if let activity = self.activity { ProcessInfo.processInfo.endActivity(activity) }
            self.activity = nil
            self.isRecording = false
            if !flag {
                self.onError?("Recording stopped early. The file may be incomplete.")
            }
        }
    }
}
