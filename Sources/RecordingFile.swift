import AVFoundation

struct RecordingFile {
    let url: URL
    let date: Date

    private static let prefix = "Recording "
    private static let nameFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss.SSS"
        return formatter
    }()
    private static let titleFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()

    static func newURL(in folder: URL) -> URL {
        folder.appendingPathComponent(prefix + nameFormatter.string(from: Date()) + ".m4a")
    }

    /// Newest first. Only files this app named, as the folder may hold other audio.
    static func recent(in folder: URL, limit: Int, excluding active: URL?) -> [RecordingFile] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return urls.compactMap { url -> RecordingFile? in
            let name = url.deletingPathExtension().lastPathComponent
            guard url.pathExtension == "m4a", name.hasPrefix(prefix),
                  url.lastPathComponent != active?.lastPathComponent,
                  let date = nameFormatter.date(from: String(name.dropFirst(prefix.count))) else { return nil }
            return RecordingFile(url: url, date: date)
        }
        .sorted { $0.date > $1.date }
        .prefix(limit)
        .map { $0 }
    }

    var title: String {
        let name = Self.titleFormatter.string(from: date)
        guard let file = try? AVAudioFile(forReading: url) else { return name }
        return name + "  (" + formatTime(Double(file.length) / file.fileFormat.sampleRate) + ")"
    }
}

func formatTime(_ time: TimeInterval) -> String {
    let s = Int(time)
    return s < 3600
        ? String(format: "%02d:%02d", s / 60, s % 60)
        : String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
}
