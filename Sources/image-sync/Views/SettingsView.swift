import SwiftUI

struct SettingsView: View {
    @Binding var rule: CopyRule
    var onSave: () -> Void

    @State private var showTemplateHelp = false
    @Environment(\.dismiss) private var dismiss

    var previewPath: String {
        let sampleDate = Calendar.current.date(from: DateComponents(year: 2024, month: 6, day: 15)) ?? Date()
        let resolved = rule.resolvedPath(for: sampleDate, ext: "JPG")
        return resolved.path
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                Image(systemName: "gear")
                    .font(.title2)
                    .foregroundColor(.accentColor)
                Text("설정")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
            }

            Divider()

            // Destination root
            VStack(alignment: .leading, spacing: 6) {
                Text("목적지 루트 경로")
                    .font(.headline)

                HStack {
                    TextField("예: /Volumes/SSD/Photos", text: $rule.destinationRoot)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))

                    Button("선택...") {
                        selectDestinationPath()
                    }
                    .buttonStyle(.bordered)
                }

                Text("사진이 복사될 최상위 폴더입니다.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Template
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("복사 규칙 템플릿")
                        .font(.headline)
                    Button(action: { showTemplateHelp.toggle() }) {
                        Image(systemName: "questionmark.circle")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("치환 변수 도움말")
                }

                TextField("예: {YYYY}/{MM}/{YYYY}-{MM}-{DD}/{EXT}", text: $rule.template)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))

                if showTemplateHelp {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(helpItems, id: \.0) { item in
                            HStack(alignment: .top, spacing: 8) {
                                Text(item.0)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundColor(.accentColor)
                                    .frame(width: 80, alignment: .leading)
                                Text(item.1)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(10)
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                }

                Button("기본값으로 재설정") {
                    rule.template = CopyRule.defaultTemplate
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundColor(.accentColor)
            }

            // Export folder
            VStack(alignment: .leading, spacing: 6) {
                Text("내보내기 폴더")
                    .font(.headline)

                Toggle("날짜 폴더 하위에 빈 폴더 자동 생성", isOn: $rule.exportFolderEnabled)

                if rule.exportFolderEnabled {
                    HStack {
                        Text("폴더명")
                            .foregroundColor(.secondary)
                            .frame(width: 48, alignment: .leading)
                        TextField("예: EXPORT", text: $rule.exportFolderName)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                    }
                }
            }

            // Preview
            VStack(alignment: .leading, spacing: 6) {
                Text("경로 미리보기")
                    .font(.headline)

                HStack {
                    Image(systemName: "folder")
                        .foregroundColor(.secondary)
                    Text(rule.destinationRoot.isEmpty ? "(목적지 루트 없음)" : previewPath)
                        .font(.system(.callout, design: .monospaced))
                        .foregroundColor(rule.destinationRoot.isEmpty ? .secondary : .primary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)

                Text("위 경로는 2024-06-15에 촬영된 JPG 파일의 예시입니다.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Divider()

            // Buttons
            HStack {
                Button("취소") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("저장") {
                    onSave()
                }
                .buttonStyle(.borderedProminent)
                .disabled(rule.destinationRoot.isEmpty || rule.template.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 500, height: 600)
    }

    private var helpItems: [(String, String)] {
        [
            ("{YYYY}", "4자리 연도 (예: 2024)"),
            ("{MM}", "2자리 월 (예: 06)"),
            ("{DD}", "2자리 일 (예: 15)"),
            ("{EXT}", "파일 확장자 대문자 (예: JPG, RAF, MP4)")
        ]
    }

    @MainActor
    private func selectDestinationPath() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.message = "사진을 복사할 목적지 루트 폴더를 선택하세요"
        panel.prompt = "선택"

        if !rule.destinationRoot.isEmpty && FileManager.default.fileExists(atPath: rule.destinationRoot) {
            panel.directoryURL = URL(fileURLWithPath: rule.destinationRoot)
        }

        let response = panel.runModal()
        if response == .OK, let url = panel.url {
            rule.destinationRoot = url.path
        }
    }
}
