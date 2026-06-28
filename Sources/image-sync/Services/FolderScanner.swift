import Foundation

enum FolderScanner {
    static let supportedExtensions: Set<String> = [
        "jpg", "jpeg",
        "raf",
        "cr2", "cr3",
        "nef", "nrw",
        "arw",
        "dng",
        "heic", "heif",
        "png",
        "mp4", "mov"
    ]

    static func scan(url: URL) async throws -> [PhotoFile] {
        return try await Task.detached(priority: .userInitiated) {
            var files: [PhotoFile] = []
            try Self.scanDirectory(url, into: &files)
            files.sort { $0.captureDate < $1.captureDate }
            return files
        }.value
    }

    private static func scanDirectory(_ dirURL: URL, into files: inout [PhotoFile]) throws {
        let fm = FileManager.default
        let contents = try fm.contentsOfDirectory(
            at: dirURL,
            includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        )

        for itemURL in contents {
            try Task.checkCancellation()

            let resourceValues = try itemURL.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .fileSizeKey])

            if resourceValues.isDirectory == true {
                // Recurse into subdirectories
                try scanDirectory(itemURL, into: &files)
            } else if resourceValues.isRegularFile == true {
                let ext = itemURL.pathExtension.lowercased()
                guard supportedExtensions.contains(ext) else { continue }

                let fileSize = Int64(resourceValues.fileSize ?? 0)
                let captureDate = EXIFReader.captureDate(for: itemURL)

                let photoFile = PhotoFile(
                    url: itemURL,
                    fileSize: fileSize,
                    captureDate: captureDate
                )
                files.append(photoFile)
            }
        }
    }
}
