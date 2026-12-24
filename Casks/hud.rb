cask "hud" do
  version "1.0.0"
  sha256 "f62d2f32056ac8db4c2f33aa6674628508f8cccfc533578e99d1f7ae4904cbe8"

  url "https://github.com/bharathkrishnan/hud/releases/download/v#{version}/HUD-#{version}.zip"
  name "HUD"
  desc "Wi-Fi diagnostics for the macOS menu bar"
  homepage "https://bharathkrishnan.github.io/hud/"

  depends_on macos: ">= :sonoma"

  app "HUD.app"

  zap trash: "~/Library/Preferences/com.bkrishnan.hud.plist"
end
