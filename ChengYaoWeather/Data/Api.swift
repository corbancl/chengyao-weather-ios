import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// 网络层：与安卓 Api.kt 逐函数对应

enum ApiError: LocalizedError {
    case http(Int)
    case empty(String)

    var errorDescription: String? {
        switch self {
        case .http(let code): return "HTTP \(code)"
        case .empty(let msg): return msg
        }
    }
}

enum Api {

    /// 聚合后端（天气数据）
    static let BASE = "https://app.ruseo.cn/weather/api.php"

    /// UpKit 在线更新服务（iOS 分发经 UpKit 页面，App 内不做版本检查）
    static let UPKIT_BASE = "https://upkit.cn"

    private static let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 10   // 连接超时
        cfg.timeoutIntervalForResource = 30  // 整体超时
        return URLSession(configuration: cfg)
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        return d
    }()

    private static func get(_ url: String) async throws -> String {
        guard let u = URL(string: url) else { throw ApiError.http(-1) }
        var req = URLRequest(url: u)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("ChengYaoWeather/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        let (data, resp) = try await session.data(for: req)
        let body = String(data: data, encoding: .utf8) ?? ""
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            if body.isEmpty, let http = resp as? HTTPURLResponse { throw ApiError.http(http.statusCode) }
            return body
        }
        return body
    }

    static func bundle(key: String, fresh: Bool = false, lat: Double? = nil, lon: Double? = nil) async throws -> WeatherBundle {
        var url = "\(BASE)?action=bundle&key=\(key)" + (fresh ? "&fresh=1" : "")
        // 分钟级降水只吃坐标，带上城市坐标避免后端再查一次
        if let lat, let lon, lat != 0, lon != 0 {
            url += "&lat=\(lat)&lon=\(lon)"
        }
        let resp = try await decoder.decode(ApiResp<WeatherBundle>.self, from: Data(get(url).utf8))
        guard let d = resp.data else { throw ApiError.empty(resp.msg ?? "数据为空") }
        return d
    }

    static func bundleByCoord(lat: Double, lon: Double) async throws -> WeatherBundle {
        let url = "\(BASE)?action=bundle&lat=\(lat)&lon=\(lon)"
        let resp = try await decoder.decode(ApiResp<WeatherBundle>.self, from: Data(get(url).utf8))
        guard let d = resp.data else { throw ApiError.empty(resp.msg ?? "定位失败") }
        return d
    }

    static func brief(keys: [String]) async -> [Brief] {
        if keys.isEmpty { return [] }
        let url = "\(BASE)?action=brief&keys=\(keys.joined(separator: ","))"
        guard let body = try? await get(url),
              let resp = try? decoder.decode(ApiResp<[Brief]>.self, from: Data(body.utf8)) else { return [] }
        return resp.data ?? []
    }

    static func locate(_ q: String) async throws -> WXLocation {
        let qq = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? q
        let url = "\(BASE)?action=locate&q=\(qq)"
        let resp = try await decoder.decode(ApiResp<WXLocation>.self, from: Data(get(url).utf8))
        guard let d = resp.data else { throw ApiError.empty(resp.msg ?? "未找到该城市") }
        return d
    }

    static func alerts(key: String) async throws -> [Alert] {
        let url = "\(BASE)?action=alerts&key=\(key)"
        let resp = try await decoder.decode(ApiResp<[Alert]>.self, from: Data(get(url).utf8))
        return resp.data ?? []
    }
}
