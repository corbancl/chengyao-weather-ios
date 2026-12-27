import SwiftUI

// 设置页：与安卓 SettingsScreen 同构。iOS 差异：
// - 推送不走本地通知 → 无系统授权引导，改「Bark 通知」分组（Key/服务器/两开关）
// - 不做应用内检查更新（iOS 经 UpKit 页面分发安装）

struct SettingsScreen: View {
    @Environment(\.palette) private var c
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var units = Units.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("设置")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(c.ink)
                    Text("澄曜天气预报 \(appVersion) · 轻量 · 无广告")
                        .font(.system(size: 11))
                        .foregroundColor(c.ink3)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 14)

                SectionLabel("单位")
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                    .padding(.bottom, 8)
                SettingsGroup {
                    SettingRow(glyph: AnyView(metricGlyph("feel", c.brand, 14)),
                               title: "温度单位",
                               sub: "首页、预报详情与桌面小组件同步生效") {
                        Segmented(options: [("℃", "c"), ("℉", "f")],
                                  value: units.tempC ? "c" : "f") { units.setTemp($0 == "c") }
                    }
                    Hairline()
                    SettingRow(glyph: AnyView(metricGlyph("wind", c.brand, 14)),
                               title: "风速单位",
                               sub: windSub) {
                        Segmented(options: [("km/h", "kmh"), ("m/s", "ms"), ("级", "level")],
                                  value: units.windMode) { units.setWind($0) }
                    }
                }

                SectionLabel("显示")
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 8)
                SettingsGroup {
                    SettingRow(glyph: AnyView(themeGlyph(c.brand, 14)),
                               title: "主题",
                               sub: "随天气与日出日落自动切换") {
                        Segmented(options: [("自动", "auto"), ("浅色", "light"), ("深色", "dark")],
                                  value: vm.themePref) { vm.setTheme($0) }
                    }
                }

                SectionLabel("Bark 通知")
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 8)
                SettingsGroup {
                    SettingRow(glyph: AnyView(bellGlyph(c.brand, 14)),
                               title: "推送 Key",
                               sub: "Bark App 里复制的 Key，推送将带澄曜 logo") {
                        TextField("Bark Key", text: Binding(
                            get: { vm.barkKey },
                            set: { vm.setBarkKey($0) }))
                            .font(.system(size: 12))
                            .foregroundColor(c.ink)
                            .multilineTextAlignment(.trailing)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .frame(width: 130)
                    }
                    Hairline()
                    SettingRow(glyph: AnyView(dataGlyph(c.brand, 14)),
                               title: "推送服务器",
                               sub: "官方 api.day.app 或自建地址（无需 https:// 前缀）") {
                        TextField("api.day.app", text: Binding(
                            get: { vm.barkServer },
                            set: { vm.setBarkServer($0) }))
                            .font(.system(size: 12))
                            .foregroundColor(c.ink)
                            .multilineTextAlignment(.trailing)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .frame(width: 130)
                    }
                    Hairline()
                    SettingRow(glyph: AnyView(warnGlyph(c.brand, 14)),
                               title: "灾害预警推送",
                               sub: "推送当前城市生效的预警（服务端 15 分钟对比）") {
                        MiniSwitch(checked: vm.barkAlerts) { vm.setBarkAlerts($0) }
                    }
                    Hairline()
                    SettingRow(glyph: AnyView(clockGlyph(c.brand, 14)),
                               title: "每日 07:00 天气提醒",
                               sub: "每天 07:00 推送当天天气概况，仅推当前城市") {
                        MiniSwitch(checked: vm.barkDaily) { vm.setBarkDaily($0) }
                    }
                }
                if let status = vm.barkStatus {
                    Text(status)
                        .font(.system(size: 10.5))
                        .foregroundColor(c.ink3)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                }

                SectionLabel("数据与关于")
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 8)
                SettingsGroup {
                    SettingRow(glyph: AnyView(dataGlyph(c.brand, 14)),
                               title: "天气数据",
                               sub: "华风爱科 · 中国气象局") {
                        Text("实时").font(.system(size: 12)).foregroundColor(c.ink3)
                    }
                    Hairline()
                    SettingRow(glyph: AnyView(broomGlyph(c.brand, 14)),
                               title: "清除本地缓存",
                               sub: "保留城市与设置，下次打开重新拉取",
                               onClick: { vm.clearCache() }) {
                        chevronRight(c.ink3, 12)
                    }
                }

                brandBlock
                    .padding(.horizontal, 20)
                    .padding(.top, 22)

                Spacer(minLength: 98)
            }
        }
        .background(c.page)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var windSub: String {
        switch units.windMode {
        case "level": return "当前按蒲福风级 0–12 级显示"
        case "ms": return "当前按米每秒显示"
        default: return "当前按公里每小时显示"
        }
    }

    private var appVersion: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        return "iOS \(v)"
    }

    /// .brand-block：18pt 内距、1pt 虚线描边、40pt 墨色 logo
    private var brandBlock: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(c.ink)
                .frame(width: 40, height: 40)
                .overlay(brandGlyph(Color.white, 22))
            VStack(alignment: .leading, spacing: 4) {
                Text("零广告 · 无后台常驻")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(c.ink)
                Text("不接入广告 SDK，不采集设备标识；仅在刷新时请求数据，缓存 10 分钟。")
                    .font(.system(size: 10.5))
                    .foregroundColor(c.ink3)
                    .lineSpacing(6.3)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundColor(c.lineStrong)
        )
    }
}
