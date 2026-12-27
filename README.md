# 澄曜天气预报 · iOS

与安卓版（[chengyao-weather](https://cnb.cool/jjtalk/chengyao-weather)）功能和界面一致的 iOS 实现。SwiftUI，最低 iOS 16。

- 数据源：`https://app.ruseo.cn/weather/api.php`（与安卓共用聚合服务）
- 构建：GitHub Actions（macos-15，无证书构建，未签名 ipa）
- 分发：UpKit（`https://upkit.cn/d/…`）——**ipa 未签名**，需用 TrollStore / 轻松签 / 全能签 / 爱思助手 / Sideloadly 自签安装
- 推送：每日 07:00 提醒与灾害预警经 Bark 服务端推送（App 内「Bark 通知」填 Key，服务端定时推送，icon 带应用 logo）
- 小组件：WidgetKit（中/横/大 + 锁屏三种），与主应用经 App Group 共享缓存

## 工程结构

```
project.yml                  # xcodegen 工程定义（CI 上生成 xcodeproj，含小组件 extension）
ChengYaoWeather/
├─ App/                      # AppViewModel（对齐安卓 AppViewModel.kt）/ App 入口
├─ Data/
│  ├─ Models.swift           # 数据模型（对齐安卓 Models.kt，全 Optional 宽松解码）
│  ├─ Api.swift              # 聚合 API 客户端
│  ├─ Repo.swift             # 网络 + 磁盘缓存（App Group 共享容器）
│  ├─ Prefs.swift            # 偏好（App Group UserDefaults，小组件同读）
│  ├─ Format.swift           # 显示层纯逻辑（对齐安卓 Common.kt + Icons.kt 顶层函数）
│  ├─ Bark.swift             # Bark 订阅注册/注销客户端
│  ├─ Units.swift            # 温度/风速单位（ObservableObject）
│  └─ Locator.swift          # 一次性定位
├─ UI/
│  ├─ Theme.swift            # 四套色板（clear/cloud/rain/night）+ 级别配色，与安卓 Theme.kt 同源
│  ├─ Glyphs.swift           # 全部自绘图标（天气图形/等压线/线稿小图标，24×24 同坐标）
│  ├─ Components.swift       # 卡片/分组/开关/分段/底栏等通用组件
│  ├─ HomeView.swift         # 首页（Hero/预警条/降水/指标/逐时/逐日/AQI/生活指数/日出日落）
│  ├─ DetailViews.swift      # 逐小时/10日/空气质量/预警详情 ×4
│  ├─ CitiesView.swift       # 城市管理（搜索/热门/编辑排序删除）
│  └─ SettingsView.swift     # 设置（单位/主题/Bark 通知/缓存）
└─ Assets.xcassets/
Widget/
└─ WeatherWidgets.swift      # WidgetKit 小组件（读 App Group 缓存，30 分钟时间线）
.github/workflows/ios-build.yml
```

## 服务端（Bark 推送，随安卓仓部署）

位于安卓仓 `server/`：

- `lib/Bark.php`：订阅存储（cache/bark_subs.json）+ bark_push（GET /{key}/{title}/{body}?group&icon）
- `api.php`：`bark_reg` / `bark_unreg` 两个 action
- `cron/bark_daily.php`：每日 07:00 天气提醒（文案对齐安卓 Daily.notifyDaily）
- `cron/bark_alerts.php`：15 分钟预警对比推送（新增才推、解除清集合、失败不清集合）

crontab（宝塔计划任务）：

```
每15分钟  /usr/bin/php /www/wwwroot/app.ruseo.cn/weather/cron/bark_alerts.php
每日07:00 /usr/bin/php /www/wwwroot/app.ruseo.cn/weather/cron/bark_daily.php
```

## 本地开发（需 macOS）

```bash
brew install xcodegen
xcodegen generate
open ChengYaoWeather.xcodeproj
```

## 本地静态检查（Windows 无 Xcode）

纯逻辑层（Models/Api/Repo/Prefs/Format/Bark）可用 Swift Windows 工具链全量 typecheck：

```bash
bash tools/check-local.sh
```

UI/Widget 层依赖苹果框架，只能由 CI 编译验证。

## 版本节奏

| 里程碑 | 内容 | 状态 |
|---|---|---|
| M1 | 数据层全量移植 + 首页数据流 + 云构建出 ipa | ✅ |
| M2 | 全页面还原 + 深浅色/天气场景换肤 | ✅ |
| M3 | Bark 设置分组 + 服务端推送（服务端待部署） | ✅ 代码就绪 |
| M4 | WidgetKit 小组件 | ✅ |
| M5 | UpKit 发版闭环 | 待真机验证 |

当前：1.0.0（M1–M4 代码完成）
