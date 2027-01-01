cask "mote" do
  version "0.2.1"
  sha256 "0d117d212ce061065a33486ec82c5f6d5006b41babf239480f09831e1a3d4234"

  url "https://github.com/SR0725/homebrew-mote/releases/download/v#{version}/Mote-#{version}-mac-arm64.dmg"
  name "Mote"
  name "塵世"
  desc "Watch a tiny planet of people live, build nations and go to war"
  homepage "https://mote.ray-realms.com/"

  livecheck do
    url "https://mote.ray-realms.com/release.json"
    strategy :json do |json|
      json["version"]
    end
  end

  depends_on arch: :arm64
  depends_on macos: :ventura

  app "Mote.app"

  zap trash: [
    "~/Library/Application Support/com.Ray-Realms.Mote",
    "~/Library/Application Support/Ray Realms/Mote",
    "~/Library/Logs/Ray Realms/Mote",
    "~/Library/Preferences/com.Ray-Realms.Mote.plist",
    "~/Library/Saved Application State/com.Ray-Realms.Mote.savedState",
  ]

  caveats "需要 macOS 13.5 以上。移除遊戲時存檔會留著，加上 --zap 才會一併刪除。"
end
