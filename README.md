# 일정관리 (iOS Schedule App)

SwiftUI로 제작된 아이폰(iOS 16+) 일정관리 앱입니다.  
Windows 환경에서 개발하고 **GitHub Actions (`macos-latest`)** 로 `.ipa` 파일을 자동 빌드한 뒤, **Sidelight**로 아이폰에 바로 설치할 수 있도록 구성되어 있습니다.

## 주요 기능
- **월간 캘린더**: 날짜별 카테고리 색상 점 표시, 오늘 바로가기, 선택 날짜 일정 조회
- **일정 추가 / 수정 / 삭제**: 제목, 메모, 카테고리(업무·개인·약속·건강·중요), 하루 종일 / 시간 설정
- **완료 체크 & 스와이프 액션**: 왼쪽 스와이프로 삭제, 오른쪽 스와이프로 완료 전환
- **전체 일정 탭**: 예정 / 전체 / 완료 필터 및 키워드 검색
- **미리 알림**: 정각, 10분 전, 30분 전, 1시간 전 로컬 알림 지원
- **자동 저장**: `UserDefaults` JSON 저장 (Sidelight 업데이트 시 데이터 유지)

## Sidelight 설치 방법
1. 이 저장소의 **Actions** 탭 → 최신 **Build iOS IPA (Sidelight)** 실행 클릭
2. 하단 **Artifacts**에서 `ScheduleApp-iOS-IPA` 다운로드 후 압축 해제 → `ScheduleApp.ipa`
3. Windows에서 **Sidelight**를 열고 `ScheduleApp.ipa`를 선택해 아이폰에 설치

## 프로젝트 구조
- `project.yml` — XcodeGen 프로젝트 정의 파일
- `.github/workflows/build-ipa.yml` — macOS 러너에서 무서명 `.ipa` 자동 빌드
- `ScheduleApp/` — SwiftUI 앱 소스코드 (`Models`, `ViewModels`, `Views`)
