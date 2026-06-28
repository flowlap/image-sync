import Foundation

struct CopyRule: Codable, Sendable {
    var destinationRoot: String
    var template: String
    var exportFolderEnabled: Bool
    var exportFolderName: String

    static let defaultTemplate = "{YYYY}/{MM}/{YYYY}-{MM}-{DD}/{EXT}"
    static let defaultExportFolderName = "EXPORT"

    init(
        destinationRoot: String = "",
        template: String = defaultTemplate,
        exportFolderEnabled: Bool = true,
        exportFolderName: String = defaultExportFolderName
    ) {
        self.destinationRoot = destinationRoot
        self.template = template
        self.exportFolderEnabled = exportFolderEnabled
        self.exportFolderName = exportFolderName
    }

    func resolvedPath(for date: Date, ext: String) -> URL {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)

        let yyyy = String(format: "%04d", year)
        let mm = String(format: "%02d", month)
        let dd = String(format: "%02d", day)
        let extUpper = ext.uppercased()

        var resolved = template
        resolved = resolved.replacingOccurrences(of: "{YYYY}", with: yyyy)
        resolved = resolved.replacingOccurrences(of: "{MM}", with: mm)
        resolved = resolved.replacingOccurrences(of: "{DD}", with: dd)
        resolved = resolved.replacingOccurrences(of: "{EXT}", with: extUpper)

        let root = URL(fileURLWithPath: destinationRoot)
        return root.appendingPathComponent(resolved)
    }

    var templateHelp: String {
        """
        치환 변수:
        {YYYY} - 4자리 연도 (예: 2024)
        {MM}   - 2자리 월 (예: 06)
        {DD}   - 2자리 일 (예: 15)
        {EXT}  - 파일 확장자 대문자 (예: JPG, RAF, MP4)

        기본 템플릿: {YYYY}/{MM}/{YYYY}-{MM}-{DD}/{EXT}
        결과 예시: 2024/06/2024-06-15/JPG/
        """
    }
}
