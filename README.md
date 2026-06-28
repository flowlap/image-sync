# Image Sync

SD 카드의 사진과 영상을 SSD/HDD로 날짜별로 정리하며 복사하는 macOS 앱입니다.

<p align="center">
  <img src="docs/images/screenshot-main.png" width="800" alt="메인 화면" />
</p>

## 기능

- **자동 날짜 분류** — EXIF/영상 메타데이터에서 촬영일을 읽어 `YYYY/MM/YYYY-MM-DD/EXT/` 구조로 정리
- **커스텀 경로 템플릿** — `{YYYY}`, `{MM}`, `{DD}`, `{EXT}` 변수로 원하는 폴더 구조 설정
- **내보내기 폴더 자동 생성** — 날짜 폴더 하위에 빈 폴더(기본값: `EXPORT`)를 자동으로 생성
- **중복 파일 처리** — 이미 존재하는 파일은 건너뛰거나 덮어쓰기 선택 가능
- **복사 미리보기** — 실제 복사 전 어떤 구조로 파일이 배치될지 확인
- **진행 상황 표시** — 복사 속도, 남은 시간, 파일 수 실시간 표시

## 설정

<p align="center">
  <img src="docs/images/screenshot-settings.png" width="800" alt="설정 화면" />
</p>

- **목적지 루트 경로** — 사진이 복사될 최상위 폴더
- **복사 규칙 템플릿** — 날짜 및 확장자 기반 하위 경로 패턴
- **내보내기 폴더** — 활성화 시 날짜 폴더마다 지정한 이름의 빈 폴더를 함께 생성

## 빌드

Xcode Command Line Tools와 Swift 5.9 이상이 필요합니다.

```bash
# 빌드
./scripts/make_app.sh

# 빌드 + /Applications 설치
./scripts/make_app.sh --install
```

## 요구 사항

- macOS 13.0 이상
