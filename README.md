# 塵世 Mote

看一顆小星球上的人生活、建國與打仗。這裡放下載檔與套件設定，不含遊戲原始碼。

目前版本：0.2.2　官方網站：<https://mote.ray-realms.com>

## Mac（Apple 晶片，macOS 13.5 以上）

- 安裝檔：[Mote-0.2.2-mac-arm64.dmg](https://github.com/SR0725/homebrew-mote/releases/download/v0.2.2/Mote-0.2.2-mac-arm64.dmg)，打開後拖進「應用程式」
- Homebrew：`brew install --cask sr0725/mote/mote`
- 一行指令：`curl -fsSL https://mote.ray-realms.com/install.sh | bash`

## Windows（64 位元 Windows 10、11）

- 安裝檔：[Mote-0.2.2-windows-x64-setup.exe](https://github.com/SR0725/homebrew-mote/releases/download/v0.2.2/Mote-0.2.2-windows-x64-setup.exe)，不需要系統管理員
- 免安裝：[Mote-0.2.2-windows-x64.zip](https://github.com/SR0725/homebrew-mote/releases/download/v0.2.2/Mote-0.2.2-windows-x64.zip)，解壓縮後執行 `Mote.exe`
- Scoop：`scoop bucket add mote https://github.com/SR0725/homebrew-mote`，再執行 `scoop install mote`
- 一行指令：`irm https://mote.ray-realms.com/install.ps1 | iex`

Windows 版目前沒有程式碼簽章，第一次執行可能會跳出「Windows 已保護您的電腦」。請先確認檔案是從這一頁或官方網站下載的，再決定要不要執行。每個檔案的 SHA-256 都寫在版本說明裡。

## 不想安裝

瀏覽器版：<https://mote-beta.ray-realms.com/>

## 存檔在哪裡

- Mac：`~/Library/Application Support/com.Ray-Realms.Mote`
- Windows：`%USERPROFILE%\AppData\LocalLow\Ray Realms\Mote`

更新和移除遊戲都不會動到存檔。

## 回報問題

到 [Issues](https://github.com/SR0725/homebrew-mote/issues) 開一則，寫上系統版本、遊戲版本、做了什麼、看到什麼，能附截圖更好。
