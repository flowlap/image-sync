import SwiftUI

struct CopyProgressView: View {
    @ObservedObject var session: CopySession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            // Title
            HStack {
                Image(systemName: iconForState)
                    .font(.title2)
                    .foregroundColor(colorForState)
                Text(titleForState)
                    .font(.title2)
                    .fontWeight(.semibold)
            }

            // Progress
            VStack(spacing: 12) {
                ProgressView(
                    value: session.progress.progressFraction,
                    total: 1.0
                )
                .progressViewStyle(.linear)
                .frame(maxWidth: .infinity)

                HStack {
                    Text("\(session.progress.copiedFiles + session.progress.skippedFiles) / \(session.progress.totalFiles) 파일")
                        .font(.callout)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "%.0f%%", session.progress.progressFraction * 100))
                        .font(.callout)
                        .fontWeight(.medium)
                }
            }

            // Current file
            if session.state == .copying && !session.progress.currentFileName.isEmpty {
                HStack {
                    Image(systemName: "doc.fill")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text(session.progress.currentFileName)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .font(.system(.callout, design: .monospaced))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
            }

            // Stats
            if session.state == .copying {
                HStack(spacing: 24) {
                    statBox(
                        icon: "gauge.medium",
                        title: "속도",
                        value: session.progress.speedFormatted
                    )
                    statBox(
                        icon: "clock",
                        title: "남은 시간",
                        value: session.progress.remainingTimeFormatted
                    )
                    statBox(
                        icon: "doc.on.doc",
                        title: "건너뜀",
                        value: "\(session.progress.skippedFiles)개"
                    )
                }
            }

            // Completion message
            if session.state == .completed {
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.title3)
                        Text("복사 완료!")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                    }
                    Text("\(session.progress.copiedFiles)개 파일 복사, \(session.progress.skippedFiles)개 파일 건너뜀")
                        .foregroundColor(.secondary)
                        .font(.callout)
                }
                .padding(.vertical, 8)
            }

            if case .failed(let msg) = session.state {
                HStack(alignment: .top) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text(msg)
                        .font(.callout)
                        .foregroundColor(.red)
                }
                .padding()
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
            }

            if session.state == .cancelled {
                HStack {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.orange)
                    Text("복사가 취소되었습니다")
                        .foregroundColor(.orange)
                }
            }

            Spacer()

            // Buttons
            HStack {
                if session.state == .copying {
                    Button("취소") {
                        session.cancelCopy()
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.red)
                }

                Spacer()

                if session.state == .completed ||
                   session.state == .cancelled ||
                   session.state == .idle {
                    if case .failed(_) = session.state {} else {
                        Button("닫기") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                if case .failed(_) = session.state {
                    Button("닫기") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(24)
        .frame(width: 480, height: 360)
        .alert("SD 카드 이미지 삭제", isPresented: $session.showDeleteConfirmation) {
            Button("취소", role: .cancel) {
                session.showDeleteConfirmation = false
                session.showUnmountConfirmation = true
            }
            Button("삭제", role: .destructive) {
                session.deleteSourceFiles()
            }
        } message: {
            Text("SD 카드의 이미지를 삭제하시겠습니까?\n\n복사된 \(session.progress.copiedFiles)개의 파일을 소스에서 삭제합니다.\n삭제된 파일은 복구할 수 없습니다.")
        }
        .alert("SD 카드 마운트 해제", isPresented: $session.showUnmountConfirmation) {
            Button("아니요", role: .cancel) {
                session.showUnmountConfirmation = false
                dismiss()
            }
            Button("마운트 해제") {
                session.unmountSDCard()
                dismiss()
            }
        } message: {
            Text("SD 카드 마운트 해제 할까요?")
        }
    }

    private var iconForState: String {
        switch session.state {
        case .copying: return "doc.on.doc.fill"
        case .completed: return "checkmark.circle.fill"
        case .cancelled: return "xmark.circle"
        case .failed(_): return "exclamationmark.triangle"
        default: return "doc.on.doc"
        }
    }

    private var colorForState: Color {
        switch session.state {
        case .copying: return .accentColor
        case .completed: return .green
        case .cancelled: return .orange
        case .failed(_): return .red
        default: return .accentColor
        }
    }

    private var titleForState: String {
        switch session.state {
        case .copying: return "파일 복사 중..."
        case .completed: return "복사 완료"
        case .cancelled: return "복사 취소됨"
        case .failed(_): return "복사 실패"
        default: return "복사 준비"
        }
    }

    private func statBox(icon: String, title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.accentColor)
            Text(value)
                .font(.callout)
                .fontWeight(.medium)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}
