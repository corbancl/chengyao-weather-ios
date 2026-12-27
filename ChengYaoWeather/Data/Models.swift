import Foundation

// 数据模型：与安卓 Models.kt 字段一一对应（全部 Optional 宽松解码，缺失即 nil）

struct ApiResp<T: Decodable>: Decodable {
    let code: Int?
    let msg: String?
    let data: T?
}

struct WXLocation: Decodable {
    var key: String?
    var name: String?
    var adm1: String?
    var adm2: String?
    var country: String?
    var lat: Double?
    var lon: Double?
    var tz: String?
    var offset: Double?
    var isAlias: Bool?
}

struct Current: Decodable {
    var time: String?
    var epoch: Int64?
    var text: String?
    var icon: Int?
    var isDay: Bool?
    var temp: Double?
    var feel: Double?
    var feelShade: Double?
    var windChill: Double?
    var humidity: Double?
    var dewPoint: Double?
    var windSpeed: Double?
    var windDir: String?
    var windDeg: Double?
    var windLevel: Int?
    var gust: Double?
    var uv: Double?
    var uvText: String?
    var pressure: Double?
    var visibility: Double?
    var cloud: Double?
    var precip1h: Double?
    var hasPrecip: Bool?
    var pubName: String?
    var past24Min: Double?
    var past24Max: Double?
    var past6Min: Double?
    var past6Max: Double?
}

struct Hourly: Decodable {
    var time: String?
    var icon: Int?
    var text: String?
    var day: Bool?
    var temp: Double?
    var feel: Double?
    var pop: Int?
    var wind: Double?
    var dir: String?
    var hum: Double?
    var uv: Double?
    var hasPrecip: Bool?
}

struct HistPoint: Decodable {
    var time: String?
    var epoch: Int64?
    var temp: Double?
    var feel: Double?
    var text: String?
    var icon: Int?
}

struct AirPollen: Decodable {
    var cat: String?
    var value: Int?
}

struct DayForecast: Decodable {
    var date: String?
    var min: Double?
    var max: Double?
    var feelMin: Double?
    var feelMax: Double?
    var dayIcon: Int?
    var dayText: String?
    var nightIcon: Int?
    var nightText: String?
    var pop: Int?
    var popNight: Int?
    var windDay: Double?
    var windDir: String?
    var windLevel: Int?
    var sunrise: String?
    var sunset: String?
    var moonPhase: String?
    var moonAge: Int?
    var hoursSun: Double?
    var aqi: AirPollen?
    var uv: AirPollen?
    var pubName: String?
    var pubTime: String?
}

struct Daily: Decodable {
    var headline: String?
    var severity: Int?
    var list: [DayForecast]?
}

struct AQI: Decodable {
    var time: String?
    var index: Int?
    var pm25: Double?
    var pm10: Double?
    var o3: Double?
    var no2: Double?
    var so2: Double?
    var co: Double?
    var source: String?
}

struct LifeIndex: Decodable {
    var id: Int?
    var name: String?
    var value: Int?
    var category: String?
    var time: String?
}

struct Alert: Decodable, Identifiable {
    var id: String?
    var title: String?
    var type: String?
    var typeId: String?
    var category: String?
    var level: String?
    var levelName: String?
    var priority: Int?
    var start: String?
    var end: String?
    /// 生效区间（epoch 秒），start/end 为空时用它们兜底
    var epochStart: Int64?
    var epochEnd: Int64?
    var text: String?
    var areas: [String]?
    var areaNames: [String]?
    var source: String?
    var ready: Bool?
    var colorHex: String?
}

struct Precip: Decodable {
    var time: String?
    var ifPre: Bool?
    var desc: String?
    var type: String?
    var interval: Int?
    var nearest: Double?
    var dir: String?
    /// 未来 2 小时降水概率（上游逐小时预报取最大，缺失为 null）
    var pop: Int?
    var series: [Double]?
}

struct WeatherBundle: Decodable {
    var location: WXLocation?
    var key: String?
    var current: Current?
    var hourly: [Hourly]?
    /// 72 小时逐时（服务端一次取 72，前 24 条同时给 hourly）
    var hourly72: [Hourly]?
    /// 过去 24 小时实况，按时间正序
    var history: [HistPoint]?
    var daily: Daily?
    var aqi: AQI?
    var indices: [LifeIndex]?
    var alerts: [Alert]?
    var precip: Precip?
}

struct BriefDay: Decodable {
    var min: Double?
    var max: Double?
    var text: String?
    var icon: Int?
    var pop: Int?
}

struct Brief: Decodable {
    var key: String?
    var ok: Bool?
    var temp: Double?
    var feel: Double?
    var text: String?
    var icon: Int?
    var isDay: Bool?
    var time: String?
    var aqi: Int?
    var today: BriefDay?
    var tomorrow: BriefDay?
}

/// 本地保存的城市（与 WXLocation 同构，额外带排序与是否定位）
struct City: Codable, Identifiable, Equatable {
    var key: String
    var name: String
    var adm1: String
    var lat: Double
    var lon: Double
    var isGps: Bool

    var id: String { key }

    init(key: String, name: String, adm1: String = "", lat: Double = 0, lon: Double = 0, isGps: Bool = false) {
        self.key = key
        self.name = name
        self.adm1 = adm1
        self.lat = lat
        self.lon = lon
        self.isGps = isGps
    }
}
