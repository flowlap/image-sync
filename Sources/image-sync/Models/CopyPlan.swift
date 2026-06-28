import Foundation

enum OverwritePolicy {
    case skip
    case overwrite
}

struct CopyPlanGroup: Identifiable {
    let id = UUID()
    let relativePath: String
    let fullPath: String
    let fileCount: Int
    let totalBytes: Int64
    let extensions: [String]
    let isExport: Bool

    var formattedSize: String {
        let bytes = Double(totalBytes)
        if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", bytes / 1024)
        } else if bytes < 1024 * 1024 * 1024 {
            return String(format: "%.1f MB", bytes / (1024 * 1024))
        } else {
            return String(format: "%.2f GB", bytes / (1024 * 1024 * 1024))
        }
    }
}

struct CopyPlan: Identifiable {
    let id = UUID()
    let groups: [CopyPlanGroup]
    let conflictCount: Int

    var totalFiles: Int { groups.reduce(0) { $0 + $1.fileCount } }
    var totalBytes: Int64 { groups.reduce(0) { $0 + $1.totalBytes } }
    var folderCount: Int { groups.count }
    var exportFolderCount: Int { groups.filter { $0.isExport }.count }

    var totalSizeFormatted: String {
        let bytes = Double(totalBytes)
        if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", bytes / 1024)
        } else if bytes < 1024 * 1024 * 1024 {
            return String(format: "%.1f MB", bytes / (1024 * 1024))
        } else {
            return String(format: "%.2f GB", bytes / (1024 * 1024 * 1024))
        }
    }
}

extension CopySession {
    func computePlan() -> CopyPlan {
        let destRoot = copyRule.destinationRoot
        let fm = FileManager.default
        var buckets: [String: (files: [PhotoFile], fullPath: String)] = [:]
        var conflictCount = 0

        for file in scannedFiles {
            let dest = copyRule.resolvedPath(for: file.captureDate, ext: file.fileExtension)
            let fullPath = dest.path
            var rel = fullPath
            if rel.hasPrefix(destRoot) {
                rel = String(rel.dropFirst(destRoot.count))
                    .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            }
            if buckets[rel] == nil {
                buckets[rel] = (files: [], fullPath: fullPath)
            }
            buckets[rel]!.files.append(file)

            let destFile = dest.appendingPathComponent(file.filename)
            if fm.fileExists(atPath: destFile.path) {
                conflictCount += 1
            }
        }

        let fileGroups = buckets.map { key, value in
            CopyPlanGroup(
                relativePath: key,
                fullPath: value.fullPath,
                fileCount: value.files.count,
                totalBytes: value.files.reduce(0) { $0 + $1.fileSize },
                extensions: Array(Set(value.files.map { $0.fileExtension.uppercased() })).sorted(),
                isExport: false
            )
        }

        // Export folder is created at the date-folder level (parent of each EXT folder)
        var exportGroups: [CopyPlanGroup] = []
        if copyRule.exportFolderEnabled && !copyRule.exportFolderName.isEmpty {
            let exportPaths = Set(fileGroups.map { URL(fileURLWithPath: $0.fullPath).deletingLastPathComponent() })
            exportGroups = exportPaths.map { dateFolder -> CopyPlanGroup in
                let exportFull = dateFolder.appendingPathComponent(copyRule.exportFolderName).path
                var rel = exportFull
                if rel.hasPrefix(destRoot) {
                    rel = String(rel.dropFirst(destRoot.count))
                        .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                }
                return CopyPlanGroup(
                    relativePath: rel,
                    fullPath: exportFull,
                    fileCount: 0,
                    totalBytes: 0,
                    extensions: [],
                    isExport: true
                )
            }
        }

        let groups = (fileGroups + exportGroups).sorted { $0.relativePath < $1.relativePath }
        return CopyPlan(groups: groups, conflictCount: conflictCount)
    }
}
