# 澄曜天气预报 · iOS

与安卓版（[chengyao-weather](https://github.com/corbancl) 私有仓）功能和界面一致的 iOS 实现。SwiftUI，最低 iOS 16。

- 数据源：`https://app.ruseo.cn/weather/api.php`（与安卓共用聚合服务）
- 构建：GitHub Actions（macos-14，无证书构建，未签名 ipa）
- 分发：UpKit（`https://upkit.cn/d/…`）——**ipa 未签名**，需用 TrollStore / 轻松签 / 全能签 / 爱思助手 / Sideloadly 自签安装
- 推送：每日 07:00 提醒与灾害预警经 Bark 服务端推送（App 内「Bark 通知」填 Key，服务端定时推送，icon 带应用 logo）

## 工程结构

```
project.yml                  # xcodegen 工程定义（CI 上生成 xcodeproj）
ChengYaoWeather/
├─ App/                      # AppViewModel（对齐安卓 AppViewModel.kt）/ App 入口
├─ Data/                     # Api / Models / Repo / Prefs / Units / Locator（逐文件对齐安卓 data/）
└─ UI/                       # SwiftUI 页面（首页/城市/设置；详情页 M2）
.github/workflows/ios-build.yml
```

## 本地开发（需 macOS）

```bash
brew install xcodegen
xcodegen generate
open ChengYaoWeather.xcodeproj
```

## 版本节奏

| 里程碑 | 内容 |
|---|---|
| M1 | 数据层全量移植 + 首页数据流 + 云构建出 ipa |
| M2 | 全页面像素级还原 + 深浅色/天气场景换肤 |
| M3 | Bark 设置分组 + 服务端推送任务联调 |
| M4 | WidgetKit 小组件 |
| M5 | UpKit 发版闭环 |

当前：1.0.0（M1）
