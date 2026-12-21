<img src="Resources/Icon.png" width="92" alt="LidFade icon">

# LidFade

LidFade fades your MacBook’s built-in backlight as you close the lid and brings it back as you open it. The transition follows the hinge, including when you change direction halfway through. Your external displays keep their own brightness.

**[Download LidFade 1.0.0 for Apple silicon](https://github.com/DeMisterio/LidFade/raw/refs/heads/main/Downloads/LidFade-1.0.0-arm64.zip)** · [SHA-256](Downloads/LidFade-1.0.0-arm64.zip.sha256) · [По-русски](#по-русски)

## Get started

1. Unzip the download and move **LidFade.app** to Applications before enabling **Launch at login**.
2. Open it and check the lid angle in the settings window. **Preview fade** briefly fades the display to black and back without closing the lid.
3. Close the window to keep LidFade running in the menu bar. Click the sun to toggle the effect. Right-click or Control-click it to open settings.

The downloadable build has an ad hoc signature and has not been notarized by Apple. macOS may block a downloaded copy. You can build it locally from the included source.

| Setting | Default | What it does |
| --- | --- | --- |
| Smooth brightness | On | Follows the hinge angle. Disabling restores the stored brightness and stops sampling. |
| Start dimming at | 68° | Choose 35°–85°. Brightness reaches zero at about 10°. |
| Launch at login | Off | Uses the macOS login item service. macOS may ask for approval. |
| Run in background | On | Keeps the menu bar item active after closing the window. Turn it off to quit when closing. |
| Language | English | Switch between English and Russian at any time. The selection is saved locally. |

## Compatibility and behavior

- macOS 14 or later and a MacBook with a readable lid angle sensor are required. The included build is arm64. Run the diagnostic below to check your model.
- LidFade reads the Apple hinge sensor through IOKit and uses the private macOS DisplayServices interface for the built-in panel. Apple may change this interface in an OS update. If either interface is missing, automatic fading is unavailable.
- The app stores the current level at the start of each fade. A manual brightness change of more than 3.5 percentage points overrides the fade. Automatic brightness can do the same.
- macOS controls sleep and wake. Fast closure can cut a transition short. When macOS resumes the app after a fade, it restores brightness over about 0.7 seconds. A missing signal or a near-closed sensor stuck for three seconds releases the fade. Use the brightness keys if the app is forcibly terminated mid-fade.
- No screen recording, overlays, network requests or external packages. The app does not prevent sleep or change lock settings.

## Build and test

With Xcode and Swift 5.9 or newer, run these commands from the repository root.

```sh
swift test
./Scripts/build.sh
dist/LidFade.app/Contents/MacOS/LidFade --diagnose
open dist/LidFade.app
```

The build script creates an app, a ZIP archive and its SHA-256 checksum under `dist/`. The diagnostic only reads the hinge angle and brightness. The tests use simulated brightness hardware.

## По-русски

LidFade плавно уменьшает яркость встроенного экрана при закрытии крышки и возвращает прежний уровень при открытии. Эффект следует за движением крышки. Внешние мониторы сохраняют свою яркость.

[Скачать для Apple silicon](https://github.com/DeMisterio/LidFade/raw/refs/heads/main/Downloads/LidFade-1.0.0-arm64.zip) · macOS 14 или новее · требуется датчик угла крышки.

1. Распакуйте архив и перенесите LidFade в «Программы». Сборка подписана локально и не прошла нотариальную проверку Apple. Если macOS блокирует запуск, приложение можно собрать из исходников по инструкции выше.
2. По умолчанию выбран английский язык. В разделе **Language** нажмите **Русский**. Изменение применится сразу.
3. Нажмите **Проверить эффект** для короткого затемнения и восстановления яркости.
4. Клик по солнцу в строке меню переключает эффект. Правый клик или Control-клик открывает настройки.

Затемнение начинается с 68°. Этот угол можно менять от 35° до 85°. Фоновая работа включена, автозапуск выключен. При быстром закрытии крышки macOS может отправить Mac в сон раньше конца перехода. Если приложение было принудительно закрыто во время затемнения, яркость можно вернуть клавишами MacBook.
