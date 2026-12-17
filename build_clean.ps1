# Build Script pour Mudoo Music Player
Write-Host "🎵 Build Mudoo Music Player..." -ForegroundColor Green

Write-Host "🧹 Nettoyage..." -ForegroundColor Yellow
flutter clean

Write-Host "⏱️ Attente 5 secondes..." -ForegroundColor Yellow
Start-Sleep -Seconds 5

Write-Host "🔨 Build APK..." -ForegroundColor Blue
flutter build apk --debug --android-skip-build-dependency-validation

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Build réussi !" -ForegroundColor Green
} else {
    Write-Host "❌ Build échoué. Code: $LASTEXITCODE" -ForegroundColor Red
}

Write-Host "Appuyez sur Entree pour continuer..." -ForegroundColor Cyan
Read-Host
