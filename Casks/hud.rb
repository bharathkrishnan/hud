cask "hud" do
  version "1.3.0"
  sha256 "f954f9f1b05a83538c36779b95d0cc43467807a7e06ceea147da281d4427d1f2"

  url "https://github.com/bharathkrishnan/hud/releases/download/v#{version}/HUD-#{version}.zip"
  name "HUD"
  desc "Wi-Fi diagnostics for the macOS menu bar"
  homepage "https://bharathkrishnan.github.io/hud/"

  auto_updates true
  depends_on macos: :sonoma

  app "HUD.app"

  zap trash: [
    "~/Library/Preferences/com.bharathkrishnan.hud.plist",
    "~/Library/Preferences/com.bkrishnan.hud.plist",
  ]
end
