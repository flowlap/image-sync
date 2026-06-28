import SwiftUI

struct CopyPlanView: View {
    let plan: CopyPlan
    let destinationRoot: String
    let onConfirm: (OverwritePolicy) -> Void
    let onCancel: () -> Void

    @State private var overwritePolicy: OverwritePolicy = .skip

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "doc.badge.plus")
                    .font(.title2)
                    .foregroundColor(.accentColor)
                Text("복사 미리보기")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 12)

            Divider()

            // Summary bar
            HStack(spacing: 20) {
                summaryChip(
                    icon: "folder.badge.plus",
                    label: "새 폴더",
                    value: "\(plan.folderCount)개"
                )
                summaryChip(
                    icon: "doc.on.doc",
                    label: "복사 파일",
                    value: "\(plan.totalFiles)개"
                )
                summaryChip(
                    icon: "folder.badge.questionmark",
                    label: "Export 폴더",
                    value: "\(plan.exportFolderCount)개"
                )
                summaryChip(
                    icon: "externaldrive",
                    label: "전체 용량",
                    value: plan.totalSizeFormatted
                )
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Conflict warning + policy picker
            if plan.conflictCount > 0 {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)

                    Text("목적지에 이미 **\(plan.conflictCount)개** 파일이 존재합니다.")
                        .font(.callout)

                    Spacer()

                    Picker("", selection: $overwritePolicy) {
                        Text("건너뜀").tag(OverwritePolicy.skip)
                        Text("덮어쓰기").tag(OverwritePolicy.overwrite)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.orange.opacity(0.08))

                Divider()
            }

            // Destination root label
            HStack {
                Text("목적지:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(destinationRoot)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)

            Divider()

            // Folder list
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(plan.groups) { group in
                        HStack(spacing: 10) {
                            Image(systemName: group.isExport ? "folder.badge.questionmark" : "folder.fill")
                                .foregroundColor(group.isExport ? .orange : .accentColor)
                                .frame(width: 20)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(group.relativePath)
                                    .font(.system(.body, design: .monospaced))
                                    .lineLimit(2)
                                    .foregroundColor(group.isExport ? .secondary : .primary)

                                if group.isExport {
                                    Text("자동 생성 (빈 폴더)")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                } else {
                                    HStack(spacing: 6) {
                                        ForEach(group.extensions, id: \.self) { ext in
                                            Text(ext)
                                                .font(.caption2)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 2)
                                                .background(Color.accentColor.opacity(0.12))
                                                .foregroundColor(.accentColor)
                                                .cornerRadius(3)
                                        }
                                    }
                                }
                            }

                            Spacer()

                            if !group.isExport {
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(group.fileCount)개")
                                        .font(.callout)
                                        .fontWeight(.medium)
                                    Text(group.formattedSize)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)

                        Divider()
                            .padding(.leading, 50)
                    }
                }
            }
            .frame(maxHeight: 360)

            Divider()

            // Action buttons
            HStack {
                Button("취소", action: onCancel)
                    .buttonStyle(.bordered)
                    .keyboardShortcut(.escape)

                Spacer()

                Button(action: { onConfirm(overwritePolicy) }) {
                    Label("복사 시작", systemImage: "doc.on.doc.fill")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .frame(width: 560)
    }

    private func summaryChip(icon: String, label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.accentColor)
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(8)
    }
}
