# MONUN Beta 3.1 — 설치 및 보안 안내 / Installation & security

공식 배포처 / Official source: https://github.com/studiomonun/monun/releases

- 공식 Studio MONUN 릴리스에서 사용 중인 OS·CPU에 맞는 파일을 선택하세요. 파일과 함께 제공된 SHA-256 체크섬을 대조하세요. 일치하지 않으면 설치하지 마세요.
- Download the installer for your OS and CPU from the official release. Compare its SHA-256 against the matching checksum file. If it differs, do not install.
- 베타 릴리스의 서명 및 공증 여부는 해당 릴리스의 검증 기록을 확인하세요. 출처나 보안 경고가 불확실하면 설치를 중단하세요. OS의 보안 기능을 끄지 마세요.
- Check the release notes for actual signing and notarization status. If the source or security warning is unclear, stop. Do not disable OS security features.

## macOS
Apple Silicon(arm64) 또는 Intel(x64) DMG를 사용합니다. Finder에서 파일을 확인하고, DMG의 안내를 읽은 뒤 Applications 폴더로 이동합니다. Gatekeeper가 앱을 차단하면 출처·서명·공증 상태를 확인하고 Apple 안내를 참고하세요. 보안 경고를 무조건 우회하지 마세요.
https://support.apple.com/en-us/102445

## Windows
x64 Setup.exe를 사용합니다. 설치 마법사의 안내를 읽으세요. SmartScreen이 실행을 차단하는 경우 공식 다운로드 및 서명 상태를 확인하세요. 확인할 수 없으면 실행하지 마세요.
https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation

## Linux
Ubuntu 24.04 LTS amd64 기준입니다. .deb는 배포판의 패키지 설치 도구로 설치하거나 터미널에서 `sudo apt install ./MONUN-v0.11.1-beta.3.1-Linux-x64.deb`를 실행합니다. 포터블 .tar.gz는 압축을 풀고 MONUN/monun을 실행합니다. 다른 배포판과 ARM64는 미검증입니다.

## 업데이트 전 / Before updating
작업 중인 모든 문서를 저장하고 백업해 주세요. 기존 버전과 설치 파일은 보존합니다. 업데이트 도구는 다운로드와 체크섬 검증 후 사용자가 별도로 선택했을 때만 설치 파일을 엽니다. 자동 설치하거나 기존 문서를 삭제하지 않습니다.

## Deutsch — Installations- und Sicherheitshinweise
Laden Sie MONUN ausschließlich aus dem oben verlinkten offiziellen GitHub-Release für Ihr Betriebssystem und Ihre Prozessorarchitektur herunter. Vergleichen Sie die SHA-256-Prüfsumme der Datei mit der zugehörigen Prüfsummendatei. Bei Abweichungen nicht installieren. Beachten Sie die im Release dokumentierte Signatur und gegebenenfalls die Apple-Notarisierung. Deaktivieren Sie keine Sicherheitsfunktionen des Betriebssystems.

- macOS: Wählen Sie Apple Silicon (arm64) oder Intel (x64). Lesen Sie die Hinweise im DMG, bevor Sie die App in den Programme-Ordner kopieren. Bei einer Gatekeeper-Warnung prüfen Sie Quelle und Signatur und beachten Sie die verlinkte Apple-Anleitung.
- Windows: Verwenden Sie die x64-Installationsdatei. Bei einer SmartScreen-Warnung prüfen Sie Quelle und Signatur; führen Sie die Datei bei Unsicherheit nicht aus.
- Linux: Die Pakete sind für Ubuntu 24.04 LTS amd64 vorgesehen. Andere Linux-Distributionen und ARM64 sind nicht geprüft. Installieren Sie das .deb mit der Paketverwaltung oder entpacken Sie das portable Archiv.

Speichern und sichern Sie Ihre Partituren vor einem Update. MONUN prüft neue Dateien vor dem Öffnen auf ihre SHA-256-Prüfsumme. Eine Installation erfolgt nur nach Ihrer ausdrücklichen Auswahl und nicht automatisch.
