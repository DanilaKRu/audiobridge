# TerraTec Phase AudioBridge - Deploy Script (PowerShell)
Write-Host "Обновление AudioBridge..." -ForegroundColor Cyan

Stop-ScheduledTask -TaskName "TerraTec Phase AudioBridge" -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500

Get-Process audiobridge -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 500

if (-not (Test-Path "C:\Program Files\TerraTec")) {
    New-Item -ItemType Directory -Path "C:\Program Files\TerraTec" -Force | Out-Null
}

Copy-Item -LiteralPath "build\Release\audiobridge.exe" -Destination "C:\Program Files\TerraTec\audiobridge.exe" -Force
Write-Host "[OK] Файл успешно скопирован в C:\Program Files\TerraTec\audiobridge.exe" -ForegroundColor Green

Start-ScheduledTask -TaskName "TerraTec Phase AudioBridge"
Start-Sleep -Seconds 1

$task = Get-ScheduledTask -TaskName "TerraTec Phase AudioBridge"
Write-Host "[OK] Статус службы в Планировщике: $($task.State)" -ForegroundColor Green
Write-Host "Обновление завершено! Звук активен." -ForegroundColor Green
