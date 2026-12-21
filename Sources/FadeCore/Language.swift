import Foundation

public enum Language: String, CaseIterable {
    case english = "en"
    case russian = "ru"

    public init(preference: String?) {
        self = preference.flatMap(Self.init(rawValue:)) ?? .english
    }

    public var name: String { self == .english ? "English" : "Русский" }

    public func text(_ phrase: Phrase) -> String {
        switch self {
        case .english: return phrase.translations.en
        case .russian: return phrase.translations.ru
        }
    }

    public func angle(_ degrees: Int) -> String {
        text(.angle).replacingOccurrences(of: "%d", with: String(degrees))
    }
}

public enum Phrase: CaseIterable {
    case disabled, unavailable, sensorMissing, reading, angle
    case smooth, start, slider, autoStart, keepRunning, backgroundOn, backgroundOff
    case language, previewing, preview, quit, hint, approval, loginError
    case settings, settingsMenu, closeWindow, quitApp, active, inactive, tooltip

    fileprivate var translations: (en: String, ru: String) {
        switch self {
        case .disabled: return ("Effect is off", "Эффект выключен")
        case .unavailable: return ("Backlight unavailable", "Подсветка недоступна")
        case .sensorMissing: return ("No sensor signal", "Датчик не отвечает")
        case .reading: return ("Checking sensor…", "Проверка датчика…")
        case .angle: return ("Lid angle · %d°", "Крышка открыта на %d°")
        case .smooth: return ("Smooth brightness", "Плавная яркость")
        case .start: return ("Start dimming at", "Начало затемнения")
        case .slider: return ("Dimming angle", "Угол начала затемнения")
        case .autoStart: return ("Launch at login", "Запускать при входе")
        case .keepRunning: return ("Run in background", "Работать в фоне")
        case .backgroundOn:
            return ("LidFade stays in the menu bar when you close this window.",
                    "После закрытия окна LidFade останется в строке меню.")
        case .backgroundOff:
            return ("Closing this window quits LidFade.", "При закрытии окна LidFade завершит работу.")
        case .language: return ("Language", "Язык")
        case .previewing: return ("Previewing…", "Проверка…")
        case .preview: return ("Preview fade", "Проверить эффект")
        case .quit: return ("Quit", "Выйти")
        case .hint:
            return ("Click the menu bar icon to toggle the effect.\nRight-click to open settings.",
                    "Клик по значку в строке меню переключает эффект.\nПравый клик открывает настройки.")
        case .approval:
            return ("Approve LidFade in Login Items.", "Подтверди запуск в настройках macOS.")
        case .loginError:
            return ("Couldn’t change launch at login. Check Login Items.",
                    "Не удалось изменить автозапуск. Проверь объекты входа в macOS.")
        case .settings: return ("LidFade Settings", "Настройки LidFade")
        case .settingsMenu: return ("LidFade Settings…", "Настройки LidFade…")
        case .closeWindow: return ("Close Window", "Закрыть окно")
        case .quitApp: return ("Quit LidFade", "Выйти из LidFade")
        case .active: return ("LidFade is on", "LidFade включён")
        case .inactive: return ("LidFade is off", "LidFade выключен")
        case .tooltip: return ("Click to toggle, right-click for settings", "Клик — переключить, правый клик — настройки")
        }
    }
}
