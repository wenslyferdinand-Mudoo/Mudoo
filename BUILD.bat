@echo off
echo.
echo ===================================
echo   Mudoo Music Player Build
echo ===================================
echo.

echo [1/3] Nettoyage en cours...
flutter clean
echo.

echo [2/3] Attente 5 secondes...
ping 127.0.0.1 -n 6 > nul
echo.

echo [3/3] Build APK...
flutter build apk --debug --android-skip-build-dependency-validation
echo.

if %ERRORLEVEL% EQU 0 (
    echo [SUCCESS] Build termine avec succes !
) else (
    echo [ERROR] Build echoue. Code: %ERRORLEVEL%
)

echo.
echo Appuyez sur une touche pour quitter...
pause > nul
