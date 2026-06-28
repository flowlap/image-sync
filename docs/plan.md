# sd2sdd — SD Card to SSD Photo Copier

## 목적

macOS에서 SD 카드의 사진 파일을 촬영일 기준으로 자동 정리하여 목적지 드라이브에 복사하는 네이티브 앱.

---

## 기술 스택

| 역할 | 선택 | 이유 |
|------|------|------|
| 언어 | Swift 5.9+ | 네이티브 macOS, 타입 안전, 빠른 파일 I/O |
| UI | SwiftUI | 선언형 UI, macOS 15 대응 |
| EXIF 파싱 | ImageIO (Apple 내장) | RAF·JPG·HEIC 모두 지원 |
| 파일 작업 | FileManager + Swift Concurrency (async/await) | 진행률 추적, 비동기 복사 |
| 경로 저장 | UserDefaults | 앱 재실행 시 마지막 경로 복원 |
| 프로젝트 형식 | Xcode 프로젝트 (.xcodeproj) | 코드서명, 샌드박스 권한 관리 |

---

## 프로젝트 구조

```
sd2sdd/
├── docs/
│   └── plan.md              # 이 파일
├── sd2sdd.xcodeproj/
└── sd2sdd/
    ├── App/
    │   ├── sd2sddApp.swift  # @main 진입점
    │   └── AppDelegate.swift
    ├── Views/
    │   ├── ContentView.swift        # 메인 뷰 (소스 선택 + 대상 선택 + 복사 시작)
    │   ├── ProgressView.swift       # 복사 진행률 뷰
    │   └── SettingsView.swift       # 규칙 편집 뷰
    ├── Models/
    │   ├── CopyRule.swift           # 경로 규칙 모델
    │   ├── PhotoFile.swift          # 파일 메타데이터 모델
    │   └── CopySession.swift        # 복사 세션 상태
    ├── Services/
    │   ├── EXIFReader.swift         # ImageIO 기반 촬영일 추출
    │   ├── FileCopier.swift         # 비동기 파일 복사 + 진행률
    │   ├── FolderScanner.swift      # 소스 디렉토리 재귀 스캔
    │   └── PathMemory.swift         # UserDefaults 경로 저장/복원
    └── sd2sdd.entitlements          # 파일 접근 권한
```

---

## 핵심 기능 명세

### 1. 소스 경로 선택

- `NSOpenPanel`로 디렉토리 선택
- 저장된 경로가 있으면 해당 경로에서 시작, 없으면 `/Volumes`에서 시작
- 선택 완료 시 `UserDefaults`에 저장
- DCIM, PRIVATE, MISC 등 이미지가 들어있는 SD 카드 구조 자동 인식

### 2. 목적지 경로 및 복사 규칙

기본 규칙 템플릿:
```
{DEST}/{YYYY}/{MM}/{YYYY}-{MM}-{DD}/{EXT}/
```

예시:
```
/Volumes/SSD/Photos/2024/06/2024-06-15/JPG/
/Volumes/SSD/Photos/2024/06/2024-06-15/RAF/
/Volumes/SSD/Photos/2024/06/2024-06-15/Export/   ← 자동 생성
```

지원 치환 변수:
| 변수 | 설명 |
|------|------|
| `{YYYY}` | 4자리 연도 |
| `{MM}` | 2자리 월 |
| `{DD}` | 2자리 일 |
| `{EXT}` | 파일 확장자 대문자 (JPG, RAF, HEIC, MP4 등) |

### 3. 날짜 추출 우선순위

1. EXIF `DateTimeOriginal` (촬영 시각, 가장 정확)
2. EXIF `DateTimeDigitized`
3. 파일 생성 날짜 (`kMDItemContentCreationDate`)
4. 파일 수정 날짜 (최후 수단)

### 4. Export 디렉토리 자동 생성

날짜 폴더 아래에 `Export/` 디렉토리를 파일 복사와 동시에 미리 생성.

### 5. 복사 진행률

- 전체 파일 수 / 복사 완료 수 표시
- 현재 복사 중인 파일명 표시
- 속도(MB/s) 및 남은 시간 추정
- 중복 파일: 파일명 + 크기 비교 후 건너뜀 (덮어쓰기 옵션 제공)

### 6. 복사 완료 후 삭제 확인

- 복사가 모두 완료되면 다이얼로그 표시:
  ```
  SD 카드의 이미지를 삭제하시겠습니까?
  삭제된 파일은 복구할 수 없습니다.
  [취소]  [삭제]
  ```
- "삭제" 선택 시 소스 파일만 삭제 (디렉토리 구조 유지)

---

## 권한 설정 (Entitlements)

```xml
<!-- sd2sdd.entitlements -->
<key>com.apple.security.files.user-selected.read-write</key>
<true/>
<key>com.apple.security.files.bookmarks.app-scope</key>
<true/>
```

Security Scoped Bookmark를 사용하여 앱 재시작 후에도 선택한 디렉토리 접근 권한 유지.

---

## 개발 단계 (서브에이전트 실행 순서)

### Phase 1 — 프로젝트 뼈대
- [ ] Xcode 프로젝트 생성 (macOS App, SwiftUI, Swift)
- [ ] 디렉토리 구조 생성
- [ ] Entitlements 설정
- [ ] `AppDelegate` + `@main` 설정

### Phase 2 — 핵심 서비스
- [ ] `EXIFReader`: ImageIO로 촬영일 추출
- [ ] `FolderScanner`: 재귀 스캔, 이미지 파일 필터
- [ ] `PathMemory`: UserDefaults + Security Scoped Bookmark
- [ ] `FileCopier`: async/await, 진행률 콜백

### Phase 3 — UI
- [ ] `ContentView`: 소스/목적지 선택, 규칙 편집, 복사 시작 버튼
- [ ] `ProgressView`: 진행률 바, 파일명, 속도
- [ ] `SettingsView`: 경로 규칙 템플릿 편집

### Phase 4 — 마무리
- [ ] 삭제 확인 다이얼로그
- [ ] 에러 핸들링 (권한 없음, 디스크 공간 부족)
- [ ] 빌드 및 테스트

---

## 지원 파일 형식

| 확장자 | 타입 |
|--------|------|
| JPG, JPEG | JPEG 이미지 |
| RAF | Fujifilm RAW |
| CR2, CR3 | Canon RAW |
| NEF, NRW | Nikon RAW |
| ARW | Sony RAW |
| DNG | Adobe DNG |
| HEIC, HEIF | Apple 고효율 이미지 |
| PNG | PNG 이미지 |
| MP4, MOV | 동영상 |

---

## 개발 환경

- macOS 14 Sonoma 이상
- Xcode 15 이상
- Swift 5.9 이상
- 최소 배포 타겟: macOS 13 Ventura
