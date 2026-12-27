import Foundation

// 偏好存储：App Group UserDefaults（小组件同读），键名与安卓 SharedPreferences 对齐

enum Prefs {

    static let K_CITIES = "cities"
    static let K_CURRENT = "current_key"
    static let K_THEME = "theme_mode"
    static let K_TEMP_UNIT = "temp_unit"
    static let K_WIND_UNIT = "wind_unit"

    // Bark 推送（iOS 专属，服务端订阅）
    static let K_BARK_KEY = "bark_key"
    static let K_BARK_SERVER = "bark_server"
    static let K_BARK_DAILY = "bark_daily"
    static let K_BARK_ALERTS = "bark_alerts"
    static let K_BARK_DEVICE = "bark_device"

    static let appGroup = "group.top.chengyao.weather"

    private static var d: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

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

    // ---------------- Bark ----------------

    static func barkKey() -> String { d.string(forKey: K_BARK_KEY) ?? "" }
    static func setBarkKey(_ v: String) { d.set(v, forKey: K_BARK_KEY) }

    static func barkServer() -> String { d.string(forKey: K_BARK_SERVER) ?? "api.day.app" }
    static func setBarkServer(_ v: String) { d.set(v, forKey: K_BARK_SERVER) }

    static func barkDaily() -> Bool { d.bool(forKey: K_BARK_DAILY) }
    static func setBarkDaily(_ on: Bool) { d.set(on, forKey: K_BARK_DAILY) }

    static func barkAlerts() -> Bool { d.bool(forKey: K_BARK_ALERTS) }
    static func setBarkAlerts(_ on: Bool) { d.set(on, forKey: K_BARK_ALERTS) }

    /// 订阅设备标识：首次使用时生成，重装会变（服务端按它去重）
    static func barkDeviceId() -> String {
        if let v = d.string(forKey: K_BARK_DEVICE), !v.isEmpty { return v }
        let v = UUID().uuidString
        d.set(v, forKey: K_BARK_DEVICE)
        return v
    }
}
