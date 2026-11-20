# Windows 11 WASAPI → ASIO Audio Bridge

[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011%20x64-blue.svg)](https://microsoft.com/windows)
[![Standard](https://img.shields.io/badge/C%2B%2B-20-brightgreen.svg)](https://en.wikipedia.org/wiki/C%2B%2B20)
[![Audio](https://img.shields.io/badge/Audio-WASAPI%20%E2%86%92%20ASIO-orange.svg)]()
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Высокопроизводительный низколатентный системный аудиомост для Windows 10 и Windows 11 на **C++20** (RtAudio 6.x, Steinberg ASIO SDK, Windows Core Audio API).

Документация разделена на две части:
* [👤 Руководство для обычных пользователей](#-для-обычных-пользователей) — какую проблему решает, где скачать готовую программу и как настроить автозапуск в пару кликов.
* [🛠️ Для технических специалистов и разработчиков](#%EF%B8%8F-для-технических-специалистов-и-разработчиков) — архитектура, внутреннее устройство, параметры командной строки, сборка из исходников и диагностика.

---

# 👤 Для обычных пользователей

### ❓ Какую проблему решает AudioBridge

Многие профессиональные и полупрофессиональные звуковые карты (в первую очередь с подключением по **FireWire (IEEE 1394)** — такие как **TerraTec Phase 24 FW**, а также линейки *E-MU, M-Audio FireWire, TC Electronic, Echo AudioFire* и др.) великолепно звучат и сегодня, но их оригинальные WDM-драйверы разрабатывались ещё для Windows XP/7. 

При работе в современных **Windows 10 и Windows 11** пользователи сталкиваются с тремя крайне неприятными проблемами:

1. **Заикания и прерывания звука при переключении видео:**  
   При переключении роликов на YouTube, перемотке, смене треков в плеере, постановке на паузу или открытии новых вкладок звук начинает «заикаться», щелкать, опаздывать на несколько секунд или вовсе пропадать до перезагрузки карты.  
   **Почему это происходит:** современный звуковой движок Windows 11 постоянно открывает и закрывает системные аудиопотоки при смене медиаконтента. Устаревшие FireWire WDM-драйверы не выдерживают таких частых переинициализаций шины и сбоят.  
   **Как решает AudioBridge:** мост держит аппаратный профессиональный **ASIO-поток к карте постоянно открытым**. Звук из Windows направляется через лёгкий виртуальный аудиокабель. Для карты воспроизведение не прерывается ни на секунду, поэтому **любые видео и треки переключаются мгновенно, гладко и без единого щелчка**.

2. **Отсутствие регулировки громкости Windows:**  
   Профессиональный протокол ASIO выдает звук напрямую на ЦАП карты на полной мощности (100%), минуя системный регулятор громкости. В итоге ползунок громкости в трее Windows и мультимедийные клавиши на клавиатуре не работают.  
   **Как решает AudioBridge:** программа в реальном времени отслеживает положение системного ползунка громкости Windows и плавно масштабирует звук перед отдачей в ASIO. Вы снова регулируете громкость как обычно — клавишами клавиатуры или значком в трее.

3. **Защита слуха и дорогой акустики (`--max-volume`):**  
   Студийные выходы FireWire-карт очень мощные. Если звук случайно включится на 100%, можно повредить наушники, мониторы или повредить слух.  
   **Как решает AudioBridge:** мост позволяет аппаратно задать комфортный максимальный предел (например, 15–20% от максимума). Даже если в Windows выставить громкость на 100%, звук никогда не превысит установленный безопасный порог.

---

### 📥 Пошаговая инструкция по установке (3 шага)

Вам **не нужно** ничего компилировать или программировать — доступна готовая сборка.

#### Шаг 1. Скачайте готовую программу
1. Перейдите в раздел **[Релизы (Releases)](https://github.com/DanilaKRu/audiobridge/releases/latest)**.
2. Скачайте архив с последней версией: **`audiobridge-v1.2.0-win64.zip`**.
3. Распакуйте `audiobridge.exe` в постоянную папку на компьютере, например:  
   `C:\Program Files\TerraTec\audiobridge.exe`

#### Шаг 2. Установите виртуальный аудиокабель
1. Скачайте и установите бесплатный драйвер **[VB-Audio Virtual Cable](https://vb-audio.com/Cable/)** (достаточно нажать *Install Driver* от имени администратора и перезагрузить компьютер при необходимости).
2. Нажмите сочетание клавиш `Win + R`, введите `mmsys.cpl` и нажмите Enter (откроется классическая панель звука Windows):
   - **Вкладка «Воспроизведение»:** нажмите правой кнопкой на **CABLE Input (VB-Audio Virtual Cable)** и выберите **«Использовать по умолчанию»**.
   - Откройте свойства `CABLE Input` → вкладка **«Дополнительно»** → установите формат: **24 бит, 48000 Гц (Студийная запись)**.
   - **Вкладка «Запись»:** откройте свойства **CABLE Output** → вкладка **«Дополнительно»** → установите тот же формат: **24 бит, 48000 Гц**.

#### Шаг 3. Настройте автозапуск в 1 клик
Чтобы мост работал незаметно в фоновом режиме, запускался вместе с Windows и корректно возобновлял работу при выходе компьютера из спящего режима, добавьте его в Планировщик заданий Windows.

Откройте **PowerShell от имени Администратора** (нажмите `Win + X` → *Терминал (Администратор)* или *PowerShell (Администратор)*) и вставьте следующий скрипт:

```powershell
# 1. Задача для фирменной панели управления TerraTec Phase Control (инициализация микшера карты)
$ActionCpl = New-ScheduledTaskAction `
    -Execute "C:\Program Files\TerraTec\PHASE 24 FireWire\CPanel\Phase24Cpl.exe" `
    -WorkingDirectory "C:\Program Files\TerraTec\PHASE 24 FireWire\CPanel\"

$TriggerLogon5s = New-ScheduledTaskTrigger -AtLogOn
$TriggerLogon5s.Delay = "PT5S"

Register-ScheduledTask `
    -TaskName "Terratec Phase Control" `
    -Action $ActionCpl `
    -Trigger $TriggerLogon5s `
    -RunLevel Highest `
    -Force

# 2. Задача для аудиомоста TerraTec Phase AudioBridge
$ActionBridge = New-ScheduledTaskAction `
    -Execute "C:\Program Files\TerraTec\audiobridge.exe" `
    -Argument '--capture "CABLE Output" --device "TerraTec" --max-volume 0.15 --headless' `
    -WorkingDirectory "C:\Program Files\TerraTec"

# Триггер 1: При входе в систему (10 секунд на готовность FireWire контроллера)
$TriggerLogon10s = New-ScheduledTaskTrigger -AtLogOn
$TriggerLogon10s.Delay = "PT10S"

# Триггер 2: При пробуждении из спящего режима (EventID 1 от Power-Troubleshooter)
$TriggerWake10s = Get-CimClass -Namespace root\Microsoft\Windows\TaskScheduler -ClassName MSFT_TaskEventTrigger
$WakeTrigger = New-CimInstance -CimClass $TriggerWake10s -ClientOnly
$WakeTrigger.Enabled = $true
$WakeTrigger.Delay = "PT10S"
$WakeTrigger.Subscription = '<QueryList><Query Id="0" Path="System"><Select Path="System">*[System[Provider[@Name=''Microsoft-Windows-Power-Troubleshooter''] and EventID=1]]</Select></Query></QueryList>'

Register-ScheduledTask `
    -TaskName "TerraTec Phase AudioBridge" `
    -Action $ActionBridge `
    -Trigger @($TriggerLogon10s, $WakeTrigger) `
    -RunLevel Highest `
    -Force

# Немедленный запуск
Start-ScheduledTask -TaskName "TerraTec Phase AudioBridge"

Write-Host "AudioBridge успешно запущен и настроен в автозагрузке!" -ForegroundColor Green
```

> **Готово!** Теперь весь звук из браузера, игр, плееров и системы воспроизводится через вашу звуковую карту без задержек и заиканий, с удобной системной регулировкой громкости.

---

# 🛠️ Для технических специалистов и разработчиков

### 📐 Архитектура и принцип работы

```
[ Приложения Windows (Браузер / YouTube, плееры, игры, мессенджеры) ]
                                   │
                                   ▼ (WASAPI Shared Mode)
      [ Устройство вывода Windows: "CABLE Input" (VB-Audio Virtual Cable) ]
                                   │ (Внутренняя виртуальная петля драйвера)
                                   ▼
      [ Устройство захвата: "CABLE Output" (eCapture Endpoint) ]
                                   │
                                   ▼
┌────────────────────────────────────────────────────────────────────────┐
│                       AudioBridge Engine (C++20)                       │
│                                                                        │
│ 1. WASAPI Capture Loop (IAudioClient / IAudioCaptureClient):           │
│    - Режим Event-Driven / Periodic Pull (Float32, 48000 Hz, 2 ch)      │
│    - Чтение без loopback-накладных расходов напрямую с виртуального пина│
│                                                                        │
│ 2. Синхронизация системной громкости:                                  │
│    - IAudioEndpointVolumeCallback на IAudioEndpointVolume              │
│    - Атомарное обновление скаляра fMasterVolume и флага bMuted         │
│                                                                        │
│ 3. Межпоточная маршрутизация (RT-Safe):                                │
│    - Lock-Free Single-Producer Single-Consumer (SPSC) Ring Buffer      │
│    - Нулевые динамические аллокации (Heap allocations = 0)             │
│    - Емкость 32768 floats (16384 стерео-сэмпла, ~341 мс)              │
│                                                                        │
│ 4. Цифровая обработка сигналов (DSP):                                  │
│    - Покадровая линейная интерполяция усиления (Gain Ramp)             │
│    - Устранение артефактов ступенчатого изменения (Zipper Noise)       │
│    - Прецизионный лимитер максимального уровня (--max-volume)          │
│    - Конвертация IEEE Float32 -> Int32 PCM (LSB)                       │
│                                                                        │
│ 5. Приоритезация потоков ОС:                                           │
│    - Windows MMCSS (Multimedia Class Scheduler Service)                │
│    - Профиль "Pro Audio" / THREAD_PRIORITY_TIME_CRITICAL               │
└──────────────────────────────────┬─────────────────────────────────────┘
                                   │
                                   ▼
 [ Steinberg ASIO SDK 2.3 / RtAudio 6.x: "ASIO for TerraTec FW Series" ]
                                   │ (Буфер 256 сэмплов @ 48 kHz = 5.33 мс)
                                   ▼
 [ Аппаратный контроллер FireWire (DICE II / BeBoB / Oxford FW970) ]
                                   │
                                   ▼
 [ TerraTec PHASE 24 FW: 24-bit / 96 kHz DAC (Аналоговые выходы 1/2) ]
```

---

### 🔬 Ключевые технические решения

* **Lock-free SPSC Ring Buffer**:
  Потоки захвата (WASAPI) и воспроизведения (ASIO) развязаны через бестекстовый кольцевой буфер с барьерами памяти `std::memory_order_acquire` / `std::memory_order_release`. Внутри критических аудиоциклов отсутствуют мьютексы, системные вызовы ядра и аллокации памяти, что гарантирует защиту от инверсии приоритетов и выпадения сэмплов (xruns).
* **Gain Ramp (интерполяция громкости)**:
  Вместо применения нового коэффициента громкости сразу ко всему блоку сэмплов, мост интерполирует громкость индивидуально для каждого сэмпла между текущим и целевым значением. Это полностью исключает щелчки при резком перемещении системного регулятора громкости.
* **Защита от повторного запуска (Named Mutex)**:
  Параллельный запуск двух инстансов моста на один ASIO-интерфейс приводит к фазовому вычитанию и гребенчатой фильтрации (Comb Filtering — «звук как из бочки»). В версию 1.2.0 встроен глобальный именованный мьютекс Windows `Local\AudioBridge_SingleInstance_Mutex`, предотвращающий запуск дублирующих процессов.
* **Скрытый режим (`--headless`)**:
  В фоновом режиме мост не выделяет консольное окно, не занимает панель задач и потребляет менее 15 МБ оперативной памяти и около 0.1% CPU.

---

### 📋 Справка по аргументам командной строки (CLI)

```text
Использование: audiobridge.exe [опции]

Опции:
  -c, --capture <pattern>   Имя или подстрока устройства записи Windows (по умолчанию: "CABLE Output")
  -d, --device <pattern>    Имя или подстрока ASIO-драйвера (по умолчанию: "TerraTec" или "Phase")
  -m, --max-volume <gain>   Ограничение максимальной громкости (0.0 .. 1.0, например 0.15, по умолчанию: 1.0)
  -b, --buffer <samples>    Размер буфера ASIO в сэмплах (192, 256, 512; по умолчанию: 256)
  -ch, --channel <firstCh>  Индекс первого выходного канала ASIO (по умолчанию: 0 = Ch 1 / Left)
  -f, --format <fmt>        Формат сэмплов ASIO: 'int32', 'float32' или 'auto' (по умолчанию: 'auto')
  -s, --silent, --headless  Работа в фоновом скрытом режиме (без всплывающего окна консоли)
  -l, --list                Вывести список всех установленных в системе ASIO-драйверов и завершить работу
  --list-endpoints          Вывести список всех конечных аудиоточек Windows (WASAPI) и завершить работу
  -h, --help                Показать справку
```

#### Примеры запуска:
```powershell
# Просмотр доступных устройств ASIO
.\audiobridge.exe --list

# Просмотр устройств Windows Core Audio
.\audiobridge.exe --list-endpoints

# Тестовый запуск с выводом подробной телеметрии (размеры буферов, уровни сигнала)
.\audiobridge.exe --capture "CABLE Output" --device "TerraTec" --max-volume 0.20

# Запуск в скрытом режиме с буфером 256 сэмплов
.\audiobridge.exe --capture "CABLE Output" --device "TerraTec" --max-volume 0.15 --headless
```

---

### 🔨 Сборка из исходников

Если вы хотите внести изменения в код или скомпилировать проект самостоятельно:

#### Системные требования:
- Windows 10 / 11 (x64)
- Visual Studio 2022 (MSVC с поддержкой C++20, Toolset v143 или новее)
- CMake версии 3.20+
- Включённый в репозиторий SDK: RtAudio 6.x и Steinberg ASIO SDK (находятся в папке `extern/`)

#### Команды сборки:
```powershell
# 1. Клонирование репозитория
git clone https://github.com/DanilaKRu/audiobridge.git
cd audiobridge

# 2. Создание проекта CMake под Visual Studio 2022 (x64)
cmake -B build -G "Visual Studio 17 2022" -A x64

# 3. Компиляция оптимизированной Release-версии
cmake --build build --config Release
```

Скомпилированный бинарный файл будет находиться в директории:  
`build/Release/audiobridge.exe`

---

### 🔍 Диагностика и устранение неполадок (FAQ)

#### 1. Звук стал «плоским», пропали низкие частоты (бас)
* **Причина:** В системе одновременно работают два экземпляра `audiobridge.exe`. Два потока передают один и тот же звук в ASIO с мизерным сдвигом по фазе, порождая гребенчатый фильтр (Comb Filtering).
* **Решение:** Начиная с версии 1.2.0, встроенный мьютекс блокирует запуск копий. Если в системе завис старый процесс предыдущих версий, завершите его:
  ```powershell
  Stop-Process -Name audiobridge -Force
  ```

#### 2. Ошибка «ASIO device not found» при запуске
* **Причина:** Аудиокарта выключена, отсоединен FireWire-кабель или не загрузился контроллер шины IEEE 1394.
* **Решение:** 
  1. Убедитесь, что индикатор питания на передней панели карты горит непрерывно.
  2. Запустите `audiobridge.exe --list` и проверьте точное название вашего ASIO-драйвера в выводе.
  3. Если имя отличается от "TerraTec", укажите его через флаг `--device "ВашеИмя"`.

#### 3. Мост выключается при закрытии окна PowerShell
* При прямом запуске исполняемого файла из окна терминала процесс привязан к сессии консоли. Для автономной работы запускайте программу через Планировщик заданий (Task Scheduler) с ключом `--headless` либо через `Start-Process`:
  ```powershell
  Start-Process "C:\Program Files\TerraTec\audiobridge.exe" -ArgumentList '--capture "CABLE Output" --device "TerraTec" --max-volume 0.15 --headless'
  ```

---

## 📄 Лицензия

Проект распространяется под лицензией **MIT**.  
Библиотека RtAudio распространяется под собственной лицензией RtAudio (MIT-like).  
Steinberg ASIO SDK является интеллектуальной собственностью Steinberg Media Technologies GmbH.
