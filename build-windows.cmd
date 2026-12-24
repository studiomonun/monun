@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0" || exit /b 1
title MONUN v0.11.1-beta.2
echo MONUN v0.11.1-beta.2
if not exist "windows\runner\main.cpp" goto incomplete
if not exist "lib\main.dart" goto incomplete
findstr /L /C:"version: 0.11.1-beta.2+22" pubspec.yaml >nul || goto incomplete
where flutter >nul 2>&1 || goto missing
call flutter pub get
if errorlevel 1 goto failed
call flutter build windows --release -t lib/main.dart
if errorlevel 1 goto failed
for /d %%A in ("build\windows\*") do if exist "%%~fA\runner\Release\MONUN.exe" (
  echo 빌드 완료. 다른 기기로 옮길 때는 Release 폴더 전체를 복사하세요.
  start "" "%%~fA\runner\Release"
)
popd
exit /b 0
:incomplete
echo 압축을 모두 풀고 MONUN_0111 폴더에서 실행하세요.
goto stop
:missing
echo Flutter를 찾지 못했습니다. Flutter SDK의 bin 폴더를 PATH에 추가하세요.
goto stop
:failed
echo 위 오류를 확인하세요. flutter doctor -v 명령으로 Windows 빌드 환경을 점검하세요.
echo Visual Studio의 C++를 사용한 데스크톱 개발 구성 요소가 필요합니다.
:stop
popd
pause
exit /b 1
