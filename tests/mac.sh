#!/bin/bash
# 在乾淨的 Mac 上真的裝一次、玩一次、拆一次。由 GitHub Actions 呼叫。
# bash tests/mac.sh dmg|brew|script <檔案夾> <截圖夾>
set -euo pipefail
way=$1; files=$(cd "$2" && pwd); mkdir -p "$3"; shots=$(cd "$3" && pwd); here=$(cd "$(dirname "$0")" && pwd)
version=$(plutil -extract version raw -o - "$files/release.json"); app=/Applications/Mote.app; web=http://127.0.0.1:8123
pass() { echo "  通過  $*"; }; fail() { echo "沒通過：$*"; exit 1; }
saves() { find "$HOME/Library/Application Support" -maxdepth 3 -type f -name 'planet.mote.gz.*' 2>/dev/null | grep -E 'gz\.[0-9a-f]{32}$' || true; }
count() { saves | grep -c . || true; }
newest() { saves | while read -r f; do stat -f %m "$f"; done | sort -n | tail -1; }
cat > "$shots/window.swift" <<'S'
import CoreGraphics
let pid = Int(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where w["kCGWindowOwnerPID"] as? Int == pid {
  let b = w["kCGWindowBounds"] as! [String: Any]; let n = { (k: String) in Int((b[k] as! NSNumber).doubleValue) }
  if n("Width") > 600 { print(w["kCGWindowNumber"]!, n("X"), n("Y"), n("Width"), n("Height")); break }
}
S
sed -i '' '1a\
import Foundation
' "$shots/window.swift"; swiftc -o "$shots/window" "$shots/window.swift"; rm "$shots/window.swift"
engine() { pgrep -f "$app/Contents/Resources/Data/StreamingAssets/Engine/node" || true; }
play() {
  local round p log id x y w h n before stamp
  for round in new load; do
    log="$shots/$way-$round.log"; before=$(count)
    "$app/Contents/MacOS/Mote" -screen-fullscreen 0 -screen-width 1000 -screen-height 620 -logFile "$log" >/dev/null 2>&1 & p=$!
    for n in $(seq 90); do [ -n "$("$shots/window" $p)" ] && break; kill -0 $p || fail '遊戲自己關掉了'; sleep 1; done
    sleep 15; read -r id x y w h < <("$shots/window" $p) || fail '沒有視窗'
    screencapture -x "$shots/$way-$round-1-menu.png"; echo "視窗 $x,$y ${w}x$h"
    osascript -e "tell application id \"com.Ray-Realms.Mote\" to activate" 2>/dev/null || true; sleep 2; n=0
    while read -r fx fy; do
      # 標題列佔掉上面那一段
      cliclick "m:$(python3 -c "print(f'{int($x+$w*$fx)},{int($y+($h-620)+620*$fy)}')")" w:1500 "c:$(python3 -c "print(f'{int($x+$w*$fx)},{int($y+($h-620)+620*$fy)}')")"
      sleep 3; n=$((n+1)); screencapture -x "$shots/$way-$round-2-click$n.png"
    done < <(python3 -c "import json;[print(*c) for c in json.load(open('$here/clicks.json'))['$round']]")
    for n in $(seq 120); do [ -n "$(engine)" ] && break; sleep 1; done; [ -n "$(engine)" ] || fail '模擬程序沒有起來'; pass '模擬程序活著'
    if [ $round = new ]; then for n in $(seq 200); do [ "$(count)" -gt "$before" ] && break; sleep 1; done; [ "$(count)" -gt "$before" ] || fail '沒有寫出存檔'; pass "存檔寫出來：$(saves | head -1 | sed "s#$HOME#~#;s/gz\..*/gz…/")"; fi
    sleep 25; screencapture -x "$shots/$way-$round-3-world.png"; kill -0 $p && [ -n "$(engine)" ] || fail '玩到一半斷掉'; pass '過了一陣子，遊戲和模擬程序都還活著'
    stamp=$(newest); sleep 1; osascript -e 'tell application id "com.Ray-Realms.Mote" to quit' || true
    for n in $(seq 40); do kill -0 $p 2>/dev/null || break; sleep 1; done; if kill -0 $p 2>/dev/null; then kill $p; fail '40 秒內沒有離開'; fi
    sleep 2; [ -z "$(engine)" ] || fail '離開後留下模擬程序'; [ "$(newest)" -gt "$stamp" ] || fail '離開時沒有存檔'; pass '正常離開，有再存一次'
    if grep -E 'Exception:|Shader error|Failed to load|無法啟動' "$log" | sort -u | head; then :; fi
    ! grep -qE 'Exception:|Shader error|無法啟動' "$log" || fail '遊戲紀錄有錯誤'; pass '遊戲紀錄沒有錯誤'
  done
}
signed() { spctl --assess --type execute -vv "$app" 2>&1 | tee /dev/stderr | grep -q 'Notarized Developer ID' || fail 'Gatekeeper 不接受'; pass 'Gatekeeper 接受，已公證'; [ "$(defaults read $app/Contents/Info CFBundleShortVersionString)" = "$version" ] || fail 版本; pass "版本 $version"; }
dmg=$(basename "$(plutil -extract files.mac.url raw -o - "$files/release.json")")
case $way in
dmg)
  [ "$(shasum -a 256 "$files/$dmg" | cut -d' ' -f1)" = "$(plutil -extract files.mac.sha256 raw -o - "$files/release.json")" ] || fail 雜湊
  # 加上瀏覽器下載才有的隔離標記，再走和玩家一樣的路
  xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;$(uuidgen)" "$files/$dmg"
  spctl --assess --type open --context context:primary-signature -vv "$files/$dmg"; xcrun stapler validate "$files/$dmg"
  hdiutil attach "$files/$dmg" -nobrowse -mountpoint /tmp/mote-disk -quiet; cp -R /tmp/mote-disk/Mote.app /Applications/; hdiutil detach /tmp/mote-disk -quiet
  xattr -p com.apple.quarantine "$app" >/dev/null || xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;$(uuidgen)" "$app"
  signed; play; rm -rf "$app";;
brew)
  brew tap-new local/mote --no-git >/dev/null; mkdir -p "$(brew --repository)/Library/Taps/local/homebrew-mote/Casks"
  cp "$files/local/mote.rb" "$(brew --repository)/Library/Taps/local/homebrew-mote/Casks/mote.rb"
  brew style "$here/../Casks/mote.rb" || fail 'Homebrew 格式'
  brew trust local/mote 2>/dev/null || true
  brew install --cask local/mote/mote; signed; play; n=$(count)
  brew uninstall --cask mote; [ ! -e "$app" ] && [ "$(count)" = "$n" ] || fail '移除後遊戲還在，或存檔不見'; pass '移除乾淨，存檔留著'
  brew install --cask local/mote/mote; brew uninstall --zap --cask mote; [ "$(count)" = 0 ] || fail '--zap 沒清掉存檔'; pass '--zap 連存檔一起清掉';;
script)
  # 走和玩家一樣的管線
  if curl -fsSL $web/install.sh | MOTE_FEED=$web/wrong.json MOTE_NO_OPEN=1 bash; then fail '雜湊不符還是裝了'; fi; [ ! -e "$app" ] || fail '留下半套'; pass '雜湊不符時不安裝'
  curl -fsSL $web/install.sh | MOTE_FEED=$web/release.json MOTE_NO_OPEN=1 bash; signed
  plutil -replace CFBundleShortVersionString -string 0.1.0 "$app/Contents/Info.plist"
  curl -fsSL $web/install.sh | MOTE_FEED=$web/release.json MOTE_NO_OPEN=1 bash; signed; pass '舊版升級'
  "$app/Contents/MacOS/Mote" -logFile "$shots/script-open.log" >/dev/null & p=$!; sleep 5
  if curl -fsSL $web/install.sh | MOTE_FEED=$web/release.json MOTE_NO_OPEN=1 bash; then fail '遊戲開著還是動手'; fi; kill -0 $p; kill $p; wait $p || true; pass '遊戲開著時不動手'
  [ -z "$(ls -d /Applications/.Mote* "${TMPDIR:-/tmp}"/mote.* 2>/dev/null)" ] || fail '留下暫存檔'; pass '沒有殘留'
  play;;
esac
echo "$way 全部通過"
