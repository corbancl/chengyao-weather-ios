import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Bark 推送订阅：与自建/官方 Bark 服务器经自有聚合后端中转。
// App 只做「注册/注销订阅」，实际推送由服务端定时任务执行：
//   bark_reg   ?device=&bark_key=&server=&city_key=&city_name=&daily=1&alerts=1
//   bark_unreg ?device=
// 服务端：cyw_bark_subs（JSON 文件存储，见 ChengYaoWeather/server/lib/Bark.php）

enum Bark {

    static let BASE = "https://app.ruseo.cn/weather/api.php"

    static func register(device: String, barkKey: String, server: String,
                         cityKey: String, cityName: String,
                         daily: Bool, alerts: Bool) async -> String? {
        let url = "\(BASE)?action=bark_reg"
            + "&device=\(enc(device))"
            + "&bark_key=\(enc(barkKey))"
            + "&server=\(enc(server))"
            + "&city_key=\(enc(cityKey))"
            + "&city_name=\(enc(cityName))"
            + "&daily=\(daily ? 1 : 0)"
            + "&alerts=\(alerts ? 1 : 0)"
        guard let resp = await getDict(url) else { return "网络请求失败，请稍后重试" }
        if resp["code"] as? Int == 0 { return nil }
        return (resp["msg"] as? String) ?? "注册失败"
    }

    static func unregister(device: String) async -> Bool {
        let url = "\(BASE)?action=bark_unreg&device=\(enc(device))"
        guard let resp = await getDict(url) else { return false }
        return resp["code"] as? Int == 0
    }

    // MARK: - 内部

    private static func enc(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? s
    }

    private static func getDict(_ url: String) async -> [String: Any]? {
        guard let u = URL(string: url) else { return nil }
        var req = URLRequest(url: u)
        req.timeoutInterval = 10
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }
}
