import Foundation

final class PathMemory {
    private static let sourceBookmarkKey = "sourcePathBookmark"
    private static let destPathKey = "destinationPath"
    private static let copyRuleKey = "copyRule"

    // MARK: - Source Path

    static func saveSourcePath(_ url: URL) {
        do {
            let bookmarkData = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(bookmarkData, forKey: sourceBookmarkKey)
        } catch {
            // Fallback: save path string if bookmark fails (e.g. in non-sandboxed apps)
            UserDefaults.standard.set(url.path, forKey: "sourcePath_fallback")
        }
    }

    static func restoreSourcePath() -> URL? {
        // Try security scoped bookmark first
        if let bookmarkData = UserDefaults.standard.data(forKey: sourceBookmarkKey) {
            do {
                var isStale = false
                let url = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                if isStale {
                    // Re-save the updated bookmark
                    saveSourcePath(url)
                }
                return url
            } catch {
                // Bookmark resolution failed, fall through to fallback
            }
        }

        // Fallback to plain path
        if let path = UserDefaults.standard.string(forKey: "sourcePath_fallback") {
            let url = URL(fileURLWithPath: path)
            if FileManager.default.fileExists(atPath: path) {
                return url
            }
        }

        // Default: /Volumes
        return URL(fileURLWithPath: "/Volumes")
    }

    // MARK: - Destination Path

    static func saveDestinationPath(_ path: String) {
        UserDefaults.standard.set(path, forKey: destPathKey)
    }

    static func restoreDestinationPath() -> String {
        return UserDefaults.standard.string(forKey: destPathKey) ?? ""
    }

    // MARK: - Copy Rule

    static func saveCopyRule(_ rule: CopyRule) {
        if let data = try? JSONEncoder().encode(rule) {
            UserDefaults.standard.set(data, forKey: copyRuleKey)
        }
    }

    static func restoreCopyRule() -> CopyRule {
        guard let data = UserDefaults.standard.data(forKey: copyRuleKey),
              let rule = try? JSONDecoder().decode(CopyRule.self, from: data) else {
            return CopyRule()
        }
        return rule
    }
}
