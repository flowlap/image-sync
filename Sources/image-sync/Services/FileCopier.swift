import Foundation

enum FileCopierError: LocalizedError {
    case destinationRootEmpty
    case cannotCreateDirectory(URL, Error)
    case cannotCopyFile(URL, Error)

    var errorDescription: String? {
        switch self {
        case .destinationRootEmpty:
            return "목적지 경로가 설정되지 않았습니다."
        case .cannotCreateDirectory(let url, let err):
            return "폴더를 생성할 수 없습니다: \(url.path)\n\(err.localizedDescription)"
        case .cannotCopyFile(let url, let err):
            return "파일 복사 실패: \(url.lastPathComponent)\n\(err.localizedDescription)"
        }
    }
}

actor FileCopier {
    func copyFiles(
        _ files: [PhotoFile],
        rule: CopyRule,
        overwritePolicy: OverwritePolicy = .skip,
        progress: @Sendable @escaping (CopyProgress) -> Void
    ) async throws {
        guard !rule.destinationRoot.isEmpty else {
            throw FileCopierError.destinationRootEmpty
        }

        let fm = FileManager.default
        let totalFiles = files.count
        let totalBytes = files.reduce(0) { $0 + $1.fileSize }

        var copiedFiles = 0
        var skippedFiles = 0
        var copiedBytes: Int64 = 0
        let startTime = Date()
        var lastReportTime = startTime

        for file in files {
            try Task.checkCancellation()

            let destDir = rule.resolvedPath(for: file.captureDate, ext: file.fileExtension)
            let destURL = destDir.appendingPathComponent(file.filename)

            // Create destination directory (including EXT subfolder)
            do {
                try fm.createDirectory(at: destDir, withIntermediateDirectories: true, attributes: nil)
            } catch {
                throw FileCopierError.cannotCreateDirectory(destDir, error)
            }

            // Create export folder alongside the EXT folder
            if rule.exportFolderEnabled && !rule.exportFolderName.isEmpty {
                let dateFolder = destDir.deletingLastPathComponent()
                let exportFolder = dateFolder.appendingPathComponent(rule.exportFolderName)
                try? fm.createDirectory(at: exportFolder, withIntermediateDirectories: true, attributes: nil)
            }

            // Handle existing file at destination
            if fm.fileExists(atPath: destURL.path) {
                switch overwritePolicy {
                case .skip:
                    skippedFiles += 1
                    copiedBytes += file.fileSize

                    let now = Date()
                    if now.timeIntervalSince(lastReportTime) >= 0.2 {
                        lastReportTime = now
                        let elapsed = now.timeIntervalSince(startTime)
                        let bps = elapsed > 0 ? Double(copiedBytes) / elapsed : 0
                        let remaining = bps > 0 ? Double(totalBytes - copiedBytes) / bps : Double.infinity
                        progress(CopyProgress(
                            totalFiles: totalFiles,
                            copiedFiles: copiedFiles,
                            skippedFiles: skippedFiles,
                            currentFileName: file.filename + " (건너뜀)",
                            bytesPerSecond: bps,
                            estimatedSecondsRemaining: remaining,
                            totalBytes: totalBytes,
                            copiedBytes: copiedBytes
                        ))
                    }
                    continue

                case .overwrite:
                    try? fm.removeItem(at: destURL)
                    do {
                        try fm.copyItem(at: file.url, to: destURL)
                    } catch {
                        throw FileCopierError.cannotCopyFile(file.url, error)
                    }
                }
            } else {
                do {
                    try fm.copyItem(at: file.url, to: destURL)
                } catch {
                    throw FileCopierError.cannotCopyFile(file.url, error)
                }
            }

            copiedFiles += 1
            copiedBytes += file.fileSize

            let now = Date()
            if now.timeIntervalSince(lastReportTime) >= 0.2 || copiedFiles + skippedFiles == totalFiles {
                lastReportTime = now
                let elapsed = now.timeIntervalSince(startTime)
                let bps = elapsed > 0 ? Double(copiedBytes) / elapsed : 0
                let remaining = bps > 0 ? Double(totalBytes - copiedBytes) / bps : Double.infinity

                progress(CopyProgress(
                    totalFiles: totalFiles,
                    copiedFiles: copiedFiles,
                    skippedFiles: skippedFiles,
                    currentFileName: file.filename,
                    bytesPerSecond: bps,
                    estimatedSecondsRemaining: remaining,
                    totalBytes: totalBytes,
                    copiedBytes: copiedBytes
                ))
            }
        }

        // Final progress report
        let elapsed = Date().timeIntervalSince(startTime)
        let bps = elapsed > 0 ? Double(copiedBytes) / elapsed : 0
        progress(CopyProgress(
            totalFiles: totalFiles,
            copiedFiles: copiedFiles,
            skippedFiles: skippedFiles,
            currentFileName: "완료",
            bytesPerSecond: bps,
            estimatedSecondsRemaining: 0,
            totalBytes: totalBytes,
            copiedBytes: copiedBytes
        ))
    }

    private func uniqueDestURL(base: URL, fm: FileManager) -> URL {
        let dir = base.deletingLastPathComponent()
        let nameWithoutExt = base.deletingPathExtension().lastPathComponent
        let ext = base.pathExtension
        var counter = 1
        var candidate = base
        while fm.fileExists(atPath: candidate.path) {
            let newName = "\(nameWithoutExt)_\(counter).\(ext)"
            candidate = dir.appendingPathComponent(newName)
            counter += 1
        }
        return candidate
    }
}
