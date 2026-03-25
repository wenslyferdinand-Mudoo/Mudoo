@echo off
echo Build Mudoo Music Player...
echo.
echo 1. Nettoyage complet...
flutter clean
echo.
echo 2. Attente 3 secondes...
timeout /t 3
echo.
echo 3. Build APK...
flutter build apk --debug --android-skip-build-dependency-validation
echo.
echo Build terminé !
pause
