cask "hud" do
  version "1.2.0"
  sha256 "9905adb52c29e0de8765f545ea54f2e273b69c307ff37812f9596e1cb0ec1a68"

  url "https://github.com/bharathkrishnan/hud/releases/download/v#{version}/HUD-#{version}.zip"
  name "HUD"
  desc "Wi-Fi diagnostics for the macOS menu bar"
  homepage "https://bharathkrishnan.github.io/hud/"

  depends_on macos: :sonoma

  app "HUD.app"

  zap trash: "~/Library/Preferences/com.bkrishnan.hud.plist"
end
