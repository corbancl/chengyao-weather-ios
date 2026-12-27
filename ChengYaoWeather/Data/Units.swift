import Foundation

// 显示单位偏好：温度（℃/℉）与风速（km/h · m/s · 蒲福风级）
// ObservableObject 对齐安卓 Compose snapshot state，改动即全 UI 刷新

final class Units: ObservableObject {

    static let shared = Units()

    @Published var tempC: Bool
    /// kmh / ms / level
    @Published var windMode: String

    private init() {
        tempC = Prefs.tempUnit() != "f"
        windMode = Prefs.windUnit()
        ShowUnits.tempC = tempC
        ShowUnits.windMode = windMode
    }

    func setTemp(_ c: Bool) {
        tempC = c
        Prefs.setTempUnit(c ? "c" : "f")
        ShowUnits.tempC = c
    }

    func setWind(_ mode: String) {
        windMode = mode
        Prefs.setWindUnit(mode)
        ShowUnits.windMode = mode
    }

    /// 摄氏度 → 当前温度单位（不取整）
    func temp(_ c: Double) -> Double { tempC ? c : c * 9.0 / 5.0 + 32.0 }
}
