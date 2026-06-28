import SwiftUI

struct ContentView: View {
    @StateObject private var session = CopySession()
    @State private var showingCopyProgress = false
    @State private var showingSettings = false
    @State private var copyPlan: CopyPlan? = nil
    @State private var sortOrder: SortOrder = .date

    enum SortOrder {
        case date, name, size, ext
    }

    var sortedFiles: [PhotoFile] {
        switch sortOrder {
        case .date: return session.scannedFiles.sorted { $0.captureDate < $1.captureDate }
        case .name: return session.scannedFiles.sorted { $0.filename < $1.filename }
        case .size: return session.scannedFiles.sorted { $0.fileSize > $1.fileSize }
        case .ext: return session.scannedFiles.sorted { $0.fileExtension < $1.fileExtension }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header bar
            headerBar
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(NSColor.windowBackgroundColor))

            Divider()

            // Path selection row
            pathSelectionRow
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

            Divider()

            // File list
            fileListArea
        }
        .sheet(isPresented: $showingCopyProgress) {
            CopyProgressView(session: session)
        }
        .sheet(item: $copyPlan) { plan in
            CopyPlanView(
                plan: plan,
                destinationRoot: session.copyRule.destinationRoot,
                onConfirm: { policy in
                    copyPlan = nil
                    session.startCopy(overwritePolicy: policy)
                },
                onCancel: {
                    copyPlan = nil
                }
            )
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(rule: $session.copyRule, onSave: {
                PathMemory.saveCopyRule(session.copyRule)
                showingSettings = false
            })
        }
        .alert("오류", isPresented: Binding(
            get: { session.errorMessage != nil },
            set: { if !$0 { session.errorMessage = nil } }
        )) {
            Button("확인") { session.errorMessage = nil }
        } message: {
            Text(session.errorMessage ?? "")
        }
        .onAppear {
            loadSavedState()
        }
        .onReceive(NotificationCenter.default.publisher(for: .openSettings)) { _ in
            showingSettings = true
        }
        .onReceive(session.$state) { newState in
            if newState == .copying {
                showingCopyProgress = true
            }
        }
    }

    private var headerBar: some View {
        HStack {
            Image(systemName: "sdcard.fill")
                .font(.title2)
                .foregroundColor(.accentColor)
            Text("SD카드 복사기")
                .font(.title2)
                .fontWeight(.semibold)

            Spacer()

            Button(action: { showingSettings = true }) {
                Image(systemName: "gear")
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .help("설정")
        }
    }

    private var pathSelectionRow: some View {
        HStack(spacing: 12) {
            // Source path
            GroupBox {
                HStack {
                    Image(systemName: "sdcard")
                        .foregroundColor(.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("소스 (SD 카드)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(session.sourceURL?.path ?? "경로를 선택하세요")
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(session.sourceURL == nil ? .secondary : .primary)
                    }
                    Spacer()
                    Button("선택") {
                        selectSourcePath()
                    }
                    .buttonStyle(.bordered)
                }
                .padding(4)
            }

            Image(systemName: "arrow.right")
                .foregroundColor(.secondary)
                .font(.title3)

            // Destination path
            GroupBox {
                HStack {
                    Image(systemName: "internaldrive")
                        .foregroundColor(.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("목적지 (SSD/HDD)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(session.copyRule.destinationRoot.isEmpty ? "경로를 선택하세요" : session.copyRule.destinationRoot)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(session.copyRule.destinationRoot.isEmpty ? .secondary : .primary)
                    }
                    Spacer()
                    Button("선택") {
                        selectDestinationPath()
                    }
                    .buttonStyle(.bordered)
                }
                .padding(4)
            }
        }
    }

    private var fileListArea: some View {
        VStack(spacing: 0) {
            // List header with stats and actions
            HStack {
                if session.state == .scanning {
                    ProgressView()
                        .scaleEffect(0.7)
                        .padding(.trailing, 4)
                    Text("스캔 중...")
                        .foregroundColor(.secondary)
                } else if !session.scannedFiles.isEmpty {
                    Text("\(session.scannedFiles.count)개 파일 · \(session.totalSizeFormatted)")
                        .foregroundColor(.secondary)
                        .font(.callout)
                } else if session.sourceURL != nil {
                    Text("파일이 없습니다")
                        .foregroundColor(.secondary)
                        .font(.callout)
                } else {
                    Text("소스 경로를 선택하면 파일 목록이 표시됩니다")
                        .foregroundColor(.secondary)
                        .font(.callout)
                }

                Spacer()

                // Sort picker
                if !session.scannedFiles.isEmpty {
                    Picker("정렬", selection: $sortOrder) {
                        Text("날짜").tag(SortOrder.date)
                        Text("이름").tag(SortOrder.name)
                        Text("크기").tag(SortOrder.size)
                        Text("확장자").tag(SortOrder.ext)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 220)
                }

                // Copy button
                Button(action: {
                    copyPlan = session.computePlan()
                }) {
                    Label("복사 시작", systemImage: "doc.on.doc")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!session.canStartCopy)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Table header
            HStack(spacing: 0) {
                Text("파일명")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 4)
                Text("날짜")
                    .frame(width: 160, alignment: .leading)
                Text("크기")
                    .frame(width: 80, alignment: .trailing)
                Text("타입")
                    .frame(width: 60, alignment: .center)
                    .padding(.trailing, 8)
            }
            .font(.caption)
            .foregroundColor(.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            if session.scannedFiles.isEmpty && session.state != .scanning {
                emptyStateView
            } else {
                fileListView
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "photo.stack")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text(session.sourceURL == nil ? "소스 경로를 선택하세요" : "지원하는 파일이 없습니다")
                .font(.title3)
                .foregroundColor(.secondary)
            if session.sourceURL != nil {
                Text("JPG, RAF, CR2, CR3, NEF, ARW, DNG, HEIC, PNG, MP4, MOV 형식을 지원합니다")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var fileListView: some View {
        List(sortedFiles) { file in
            HStack(spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: file.isVideo ? "video" : "photo")
                        .foregroundColor(.secondary)
                        .frame(width: 16)
                    Text(file.filename)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4)

                Text(file.formattedDate)
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .frame(width: 160, alignment: .leading)

                Text(file.formattedSize)
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .frame(width: 80, alignment: .trailing)

                Text(file.fileExtension)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(extensionColor(file.fileExtension).opacity(0.15))
                    .foregroundColor(extensionColor(file.fileExtension))
                    .cornerRadius(4)
                    .frame(width: 60, alignment: .center)
                    .padding(.trailing, 8)
            }
            .padding(.vertical, 2)
        }
        .listStyle(.plain)
    }

    private func extensionColor(_ ext: String) -> Color {
        switch ext.uppercased() {
        case "JPG", "JPEG": return .blue
        case "RAF": return .green
        case "CR2", "CR3": return .red
        case "NEF", "NRW": return .yellow
        case "ARW": return .orange
        case "DNG": return .purple
        case "HEIC", "HEIF": return .cyan
        case "PNG": return .mint
        case "MP4", "MOV": return .pink
        default: return .gray
        }
    }

    // MARK: - Actions

    @MainActor
    private func selectSourcePath() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "SD 카드 또는 소스 폴더를 선택하세요"
        panel.prompt = "선택"

        // Set starting directory
        if let savedURL = PathMemory.restoreSourcePath(),
           FileManager.default.fileExists(atPath: savedURL.path) {
            panel.directoryURL = savedURL
        } else {
            panel.directoryURL = URL(fileURLWithPath: "/Volumes")
        }

        let response = panel.runModal()
        if response == .OK, let url = panel.url {
            session.sourceURL = url
            PathMemory.saveSourcePath(url)
            session.reset()
            session.sourceURL = url
            session.scan()
        }
    }

    @MainActor
    private func selectDestinationPath() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.message = "사진을 복사할 목적지 폴더를 선택하세요"
        panel.prompt = "선택"

        let currentDest = session.copyRule.destinationRoot
        if !currentDest.isEmpty && FileManager.default.fileExists(atPath: currentDest) {
            panel.directoryURL = URL(fileURLWithPath: currentDest)
        }

        let response = panel.runModal()
        if response == .OK, let url = panel.url {
            session.copyRule.destinationRoot = url.path
            PathMemory.saveDestinationPath(url.path)
            PathMemory.saveCopyRule(session.copyRule)
        }
    }

    private func loadSavedState() {
        session.copyRule = PathMemory.restoreCopyRule()
        let savedPath = PathMemory.restoreDestinationPath()
        if !savedPath.isEmpty {
            session.copyRule.destinationRoot = savedPath
        }

        // Restore last source path if still accessible
        if let savedSource = PathMemory.restoreSourcePath(),
           FileManager.default.fileExists(atPath: savedSource.path),
           savedSource.path != "/Volumes" {
            session.sourceURL = savedSource
            session.scan()
        }
    }
}

