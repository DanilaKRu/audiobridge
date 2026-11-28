@echo off
chcp 65001 >nul
:: Elevate script to Administrator if not already elevated
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [i] Требуются права Администратора для обновления C:\Program Files\TerraTec\
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo ========================================================
echo   TerraTec Phase AudioBridge - Обновление программы
echo ========================================================
echo.

echo [*] Остановка задачи в Планировщике...
schtasks /end /tn "TerraTec Phase AudioBridge" >nul 2>&1
timeout /t 1 /nobreak >nul

echo [*] Завершение активных процессов audiobridge.exe...
taskkill /f /im audiobridge.exe >nul 2>&1
timeout /t 1 /nobreak >nul

if not exist "C:\Program Files\TerraTec" mkdir "C:\Program Files\TerraTec"

echo [*] Копирование build\Release\audiobridge.exe в C:\Program Files\TerraTec\...
copy /y "build\Release\audiobridge.exe" "C:\Program Files\TerraTec\audiobridge.exe"

if %errorlevel% equ 0 (
    echo [OK] Файл audiobridge.exe успешно скопирован!
) else (
    echo [ERROR] Ошибка копирования файла!
    pause
    exit /b 1
)

echo [*] Запуск задачи в Планировщике...
schtasks /run /tn "TerraTec Phase AudioBridge" >nul 2>&1

echo.
echo ========================================================
echo   Обновление успешно завершено! Звук активен.
echo ========================================================
timeout /t 4
