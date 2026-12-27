import Foundation

// 偏好存储：UserDefaults，键名与安卓 SharedPreferences 对齐

enum Prefs {

    static let K_CITIES = "cities"
    static let K_CURRENT = "current_key"
    static let K_THEME = "theme_mode"
    static let K_TEMP_UNIT = "temp_unit"
    static let K_WIND_UNIT = "wind_unit"

    private static var d: UserDefaults { UserDefaults.standard }

    static func cities() -> [City] {
        guard let raw = d.string(forKey: K_CITIES), !raw.isEmpty,
              let data = raw.data(using: .utf8),
              let list = try? JSONDecoder().decode([City].self, from: data) else { return [] }
        return list
    }

    static func saveCities(_ list: [City]) {
        if let data = try? JSONEncoder().encode(list) {
            d.set(String(data: data, encoding: .utf8) ?? "", forKey: K_CITIES)
        }
    }

    static func currentKey() -> String { d.string(forKey: K_CURRENT) ?? "" }
    static func setCurrentKey(_ key: String) { d.set(key, forKey: K_CURRENT) }

    /// auto / light / dark
    static func themeMode() -> String { d.string(forKey: K_THEME) ?? "auto" }
    static func setThemeMode(_ mode: String) { d.set(mode, forKey: K_THEME) }

    /// c / f
    static func tempUnit() -> String { d.string(forKey: K_TEMP_UNIT) ?? "c" }
    static func setTempUnit(_ unit: String) { d.set(unit, forKey: K_TEMP_UNIT) }

    /// kmh / ms / level
    static func windUnit() -> String { d.string(forKey: K_WIND_UNIT) ?? "kmh" }
    static func setWindUnit(_ unit: String) { d.set(unit, forKey: K_WIND_UNIT) }
}
