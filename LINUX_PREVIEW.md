# MONUN Beta 3.0 — Linux preview 1

기존 MONUN Beta 3.0 (macOS, Windows) 소스에서 Linux를 별도 지원하는 실험 배포입니다. 기존 릴리스 태그와 파일은 변경하지 않습니다.

## 대상
- Ubuntu 24.04 LTS x86_64 (amd64) 기준으로 빌드합니다. 다른 배포판, ARM64는 지원 확인 전입니다.
- Debian 패키지(.deb) 및 포터블 압축본(.tar.gz), 파일별 SHA-256을 제공합니다.
- 설치 시 `sudo apt install ./MONUN-v0.11.1-beta.3.0-linux.1-Linux-x64.deb`를 사용하거나 압축을 풀고 MONUN 폴더의 `monun`을 실행합니다.
- 포터블본은 GTK3, GStreamer 1.0 (base/good/audio sink) 및 호환 C/C++ 런타임이 설치되어 있어야 합니다.

## Linux 구현
- GTK3 실행 환경과 경로 저장, Windows와 동일한 Ctrl/Alt 단축키 배치.
- GTK 네이티브 파일 열기/저장 대화상자, 읽기 크기 제한 및 원자적 파일 저장.
- PNG→JPG, 로컬 글꼴 및 이미지 선택, mailto 연결, GStreamer WAV 재생·중지.
- Linux용 앱 아이콘과 메뉴 등록은 .deb 설치 시 제공됩니다.

## 검증과 제한
자동 CI는 Flutter SDK 버전/커밋, 잠금 의존성, 정적 분석, 전체 테스트, Linux 단축키 회귀 테스트, 가상 디스플레이에서 네이티브 JPEG·입력 검증·무음 WAV 재생/정지, 앱 실행 및 패키지 설치를 검증한 뒤 배포합니다.
사용자 실제 Linux 데스크톱의 한글 IME, 파일 대화상자, 오디오 장치, 문서 출력 및 인쇄는 추가 확인이 필요합니다. 기존 악보 파일은 복사본으로 먼저 시험하세요.
