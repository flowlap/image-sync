import Foundation

struct PhotoFile: Identifiable, Sendable {
    let id: UUID
    let url: URL
    let filename: String
    let fileExtension: String
    let fileSize: Int64
    let captureDate: Date
    let isVideo: Bool

    init(url: URL, fileSize: Int64, captureDate: Date) {
        self.id = UUID()
        self.url = url
        self.filename = url.lastPathComponent
        self.fileExtension = url.pathExtension.uppercased()
        self.fileSize = fileSize
        self.captureDate = captureDate
        let videoExtensions = ["MP4", "MOV"]
        self.isVideo = videoExtensions.contains(url.pathExtension.uppercased())
    }

    var formattedSize: String {
        let bytes = Double(fileSize)
        if bytes < 1024 {
            return String(format: "%.0f B", bytes)
        } else if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", bytes / 1024)
        } else if bytes < 1024 * 1024 * 1024 {
            return String(format: "%.1f MB", bytes / (1024 * 1024))
        } else {
            return String(format: "%.2f GB", bytes / (1024 * 1024 * 1024))
        }
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: captureDate)
    }
}
