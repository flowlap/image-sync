import Foundation
import ImageIO
import AVFoundation

enum EXIFReader {
    private static let exifDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "yyyy:MM:dd HH:mm:ss"
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone.current
        return df
    }()

    private static let videoExtensions: Set<String> = ["mp4", "mov"]

    static func captureDate(for url: URL) -> Date {
        let ext = url.pathExtension.lowercased()

        // Video files: use AVFoundation metadata
        if videoExtensions.contains(ext) {
            if let date = videoDate(from: url) {
                return date
            }
        } else {
            // Image files: try ImageIO for EXIF (JPG, RAF, CR2, CR3, HEIC, etc.)
            if let date = exifDate(from: url) {
                return date
            }
        }

        // Fallback to file system dates.
        // On FAT32/exFAT SD cards, modificationDate preserves the camera's write time
        // and is more reliable than creationDate, which macOS may reset on mount.
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path) {
            if let modDate = attrs[.modificationDate] as? Date {
                return modDate
            }
            if let creationDate = attrs[.creationDate] as? Date {
                return creationDate
            }
        }

        return Date()
    }

    private static func videoDate(from url: URL) -> Date? {
        let asset = AVAsset(url: url)
        // AVAsset.creationDate reflects the QuickTime/MP4 'creation_time' metadata
        // written by the camera at the moment of recording.
        var result: Date? = nil
        let semaphore = DispatchSemaphore(value: 0)

        Task {
            // Try creationDate first
            if let item = try? await asset.load(.creationDate),
               let date = try? await item.load(.dateValue) {
                result = date
                semaphore.signal()
                return
            }
            // Scan common metadata keys as fallback
            if let formats = try? await asset.load(.availableMetadataFormats) {
                for format in formats {
                    if let metas = try? await asset.loadMetadata(for: format) {
                        for meta in metas {
                            if meta.commonKey == .commonKeyCreationDate || meta.commonKey == .commonKeyLastModifiedDate {
                                if let date = try? await meta.load(.dateValue) {
                                    result = date
                                    semaphore.signal()
                                    return
                                }
                            }
                        }
                    }
                }
            }
            semaphore.signal()
        }

        semaphore.wait()
        return result
    }

    private static func exifDate(from url: URL) -> Date? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }

        guard let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            return nil
        }

        // Try EXIF dictionary first
        if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            if let dateStr = exif[kCGImagePropertyExifDateTimeOriginal] as? String,
               let date = exifDateFormatter.date(from: dateStr) {
                return date
            }
            if let dateStr = exif[kCGImagePropertyExifDateTimeDigitized] as? String,
               let date = exifDateFormatter.date(from: dateStr) {
                return date
            }
        }

        // Try TIFF dictionary for DateTime
        if let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            if let dateStr = tiff[kCGImagePropertyTIFFDateTime] as? String,
               let date = exifDateFormatter.date(from: dateStr) {
                return date
            }
        }

        return nil
    }
}
