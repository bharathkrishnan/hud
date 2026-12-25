cask "hud" do
  version "1.4.0"
  sha256 "ebf5543531d13db7a9e393f1d86e251d69c7af1a65e55f46977f81012c5b582b"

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
