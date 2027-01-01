cask "mote" do
  version "0.2.0"
  sha256 "23dfea8c82c14eacd621b2a03ec37d7f00d966f9db2c5797c8a2bbe4848daf5d"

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
  depends_on macos: ">= :ventura"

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
