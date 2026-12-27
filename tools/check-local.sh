#!/bin/bash
# 本地静态编译检查（Windows，纯逻辑层）
# 覆盖：Models / Api / Repo / Prefs —— 只依赖 Foundation，Windows Swift 可验证
# 不覆盖：Units(Combine) / Locator+UI(SwiftUI/CoreLocation) —— 苹果框架，只能在 CI 验证
# 前置：Swift 6.4.4 Windows 工具链（装于 %LocalAppData%\Programs\Swift）
set -e
TC="$LOCALAPPDATA/Programs/Swift/Toolchains/6.4.4+Asserts"
SDK="$LOCALAPPDATA/Programs/Swift/Platforms/6.4.4/Windows.platform/Developer/SDKs/Windows.sdk"
cd "$(dirname "$0")/../ChengYaoWeather"
"/c/Users/Administrator/AppData/Local/Programs/Swift/Toolchains/6.4.4+Asserts/usr/bin/swiftc.exe" \
  -typecheck \
  -sdk "C:/Users/Administrator/AppData/Local/Programs/Swift/Platforms/6.4.4/Windows.platform/Developer/SDKs/Windows.sdk" \
  Data/Models.swift Data/Api.swift Data/Repo.swift Data/Prefs.swift
echo "✅ 本地 typecheck 通过（纯逻辑层）"
