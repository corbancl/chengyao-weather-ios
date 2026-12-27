#!/bin/bash
# 单次查询最新构建结果；成功查产物，失败经镜像拉日志取 error 行
sleep 900
cd /d/idea/ChengYaoWeatherIOS
R=$(curl -s --max-time 20 "https://api.github.com/repos/corbancl/chengyao-weather-ios/actions/runs?per_page=1" | python -c "import sys,json;r=json.load(sys.stdin)['workflow_runs'][0];print(r['run_number'],r['status'],r['conclusion'],r['head_sha'][:7])")
echo "RUN: $R"
set -- $R
if [ "$2" = "completed" ] && [ "$3" = "success" ]; then
  curl -s --max-time 30 "https://api.github.com/repos/corbancl/chengyao-weather-ios/releases" | python -c "import sys,json
for r in json.load(sys.stdin)[:1]:
    for a in r.get('assets',[]): print('RELEASE-ASSET:', r['tag_name'], a['name'], a['size'])"
elif [ "$2" = "completed" ] && [ "$3" = "failure" ]; then
  RUNID=$(curl -s --max-time 20 "https://api.github.com/repos/corbancl/chengyao-weather-ios/actions/runs?per_page=1" | python -c "import sys,json;print(json.load(sys.stdin)['workflow_runs'][0]['id'])")
  J=$(curl -s --max-time 20 "https://api.github.com/repos/corbancl/chengyao-weather-ios/actions/runs/$RUNID/jobs" | python -c "import sys,json;print(json.load(sys.stdin)['jobs'][0]['id'])")
  curl -s --max-time 20 "https://api.github.com/repos/corbancl/chengyao-weather-ios/check-runs/$J/annotations" | python -c "import sys,json
for a in json.load(sys.stdin): print('ANN:', (a.get('message') or '')[:150])"
  curl -4 -sL --max-time 45 "https://gh-proxy.com/https://github.com/corbancl/chengyao-weather-ios/releases/download/ci-$1/build_full.log" -o build_full.log
  grep -E "error:" build_full.log | head -15
else
  echo "still-building-or-queued"
fi
rm -f build_full.log
