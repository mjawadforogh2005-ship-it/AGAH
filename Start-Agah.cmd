@echo off
setlocal
pushd "%~dp0"
if exist "C:\development\flutter\bin\cache\dart-sdk\bin\dart.exe" (
  "C:\development\flutter\bin\cache\dart-sdk\bin\dart.exe" --disable-dart-dev "%~dp0tool\preview.dart"
) else (
  call dart --disable-dart-dev "%~dp0tool\preview.dart"
)
if errorlevel 1 (
  echo The preview could not start. Check the message above and README.md.
  pause
)
popd
endlocal
