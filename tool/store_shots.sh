#!/bin/sh
# 스토어 스크린샷: sh tool/store_shots.sh <iOS 시뮬레이터 id> <저장 폴더>
# 상태 표시줄을 9:41로 맞추고, 테스트가 SHOT:이름을 찍을 때마다 화면을 캡처한다. 끝나면 앱을 지운다.
set -e
DEV=$1 OUT=$2
mkdir -p "$OUT"
xcrun simctl status_bar "$DEV" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl uninstall "$DEV" com.gamsaolim.app || true
flutter test integration_test/store_shots_test.dart -d "$DEV" 2>&1 | while IFS= read -r line; do
  case "$line" in *SHOT:*) n=${line##*SHOT:}; sleep 1; xcrun simctl io "$DEV" screenshot "$OUT/$n.png" >/dev/null 2>&1; echo "찍음 $n";; *passed*|*failed*|*rror*) echo "$line";; esac
done
xcrun simctl uninstall "$DEV" com.gamsaolim.app || true
