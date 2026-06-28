import Foundation
import SwiftUI

struct CopyProgress: Sendable {
    var totalFiles: Int
    var copiedFiles: Int
    var skippedFiles: Int
    var currentFileName: String
    var bytesPerSecond: Double
    var estimatedSecondsRemaining: Double
    var totalBytes: Int64
    var copiedBytes: Int64

    var progressFraction: Double {
        guard totalFiles > 0 else { return 0 }
        return Double(copiedFiles + skippedFiles) / Double(totalFiles)
    }

    var speedFormatted: String {
        let mbps = bytesPerSecond / (1024 * 1024)
        return String(format: "%.1f MB/s", mbps)
    }

    var remainingTimeFormatted: String {
        if estimatedSecondsRemaining.isInfinite || estimatedSecondsRemaining.isNaN || estimatedSecondsRemaining < 0 {
            return "계산 중..."
        }
        let secs = Int(estimatedSecondsRemaining)
        if secs < 60 {
            return "\(secs)초 남음"
        } else if secs < 3600 {
            return "\(secs / 60)분 \(secs % 60)초 남음"
        } else {
            return "\(secs / 3600)시간 \((secs % 3600) / 60)분 남음"
        }
    }
}

enum CopySessionState: Equatable {
    case idle
    case scanning
    case ready
    case copying
    case completed
    case failed(String)
    case cancelled
}

@MainActor
final class CopySession: ObservableObject {
    @Published var sourceURL: URL?
    @Published var copyRule: CopyRule = CopyRule()
    @Published var scannedFiles: [PhotoFile] = []
    @Published var state: CopySessionState = .idle
    @Published var progress: CopyProgress = CopyProgress(
        totalFiles: 0,
        copiedFiles: 0,
        skippedFiles: 0,
        currentFileName: "",
        bytesPerSecond: 0,
        estimatedSecondsRemaining: 0,
        totalBytes: 0,
        copiedBytes: 0
    )
    @Published var showDeleteConfirmation: Bool = false
    @Published var showUnmountConfirmation: Bool = false
    @Published var showSettings: Bool = false
    @Published var errorMessage: String?

    private var copyTask: Task<Void, Never>?

    var canStartCopy: Bool {
        sourceURL != nil &&
        !copyRule.destinationRoot.isEmpty &&
        !scannedFiles.isEmpty &&
        state == .ready
    }

    var totalSizeFormatted: String {
        let total = scannedFiles.reduce(0) { $0 + $1.fileSize }
        let bytes = Double(total)
        if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", bytes / 1024)
        } else if bytes < 1024 * 1024 * 1024 {
            return String(format: "%.1f MB", bytes / (1024 * 1024))
        } else {
            return String(format: "%.2f GB", bytes / (1024 * 1024 * 1024))
        }
    }

    func scan() {
        guard let sourceURL = sourceURL else { return }
        state = .scanning
        scannedFiles = []

        Task {
            do {
                let files = try await FolderScanner.scan(url: sourceURL)
                await MainActor.run {
                    self.scannedFiles = files
                    self.state = files.isEmpty ? .idle : .ready
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.state = .failed(error.localizedDescription)
                }
            }
        }
    }

    func startCopy(overwritePolicy: OverwritePolicy = .skip) {
        guard canStartCopy else { return }
        let files = scannedFiles
        let rule = copyRule

        state = .copying
        copyTask = Task {
            do {
                let copier = FileCopier()
                try await copier.copyFiles(files, rule: rule, overwritePolicy: overwritePolicy) { [weak self] prog in
                    Task { @MainActor [weak self] in
                        self?.progress = prog
                    }
                }
                await MainActor.run {
                    self.state = .completed
                    self.showDeleteConfirmation = true
                }
            } catch is CancellationError {
                await MainActor.run {
                    self.state = .cancelled
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.state = .failed(error.localizedDescription)
                }
            }
        }
    }

    func cancelCopy() {
        copyTask?.cancel()
        copyTask = nil
        state = .cancelled
    }

    func deleteSourceFiles() {
        guard let sourceURL = sourceURL else { return }
        let files = scannedFiles
        Task {
            for file in files {
                try? FileManager.default.removeItem(at: file.url)
            }
            await MainActor.run {
                self.scannedFiles = []
                self.state = .idle
                self.showDeleteConfirmation = false
                self.showUnmountConfirmation = true
            }
            _ = sourceURL
        }
    }

    func unmountSDCard() {
        guard let sourceURL = sourceURL else { return }
        let mountPath = sourceURL.path
        Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
            process.arguments = ["unmount", mountPath]
            try? process.run()
            process.waitUntilExit()
        }
    }

    func reset() {
        copyTask?.cancel()
        copyTask = nil
        scannedFiles = []
        state = .idle
        progress = CopyProgress(
            totalFiles: 0,
            copiedFiles: 0,
            skippedFiles: 0,
            currentFileName: "",
            bytesPerSecond: 0,
            estimatedSecondsRemaining: 0,
            totalBytes: 0,
            copiedBytes: 0
        )
        showDeleteConfirmation = false
        showUnmountConfirmation = false
        errorMessage = nil
    }
}
