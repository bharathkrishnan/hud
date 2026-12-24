cask "hud" do
  version "1.1.0"
  sha256 "d11ebbd19c2dafcac35b13728a6b8824deab680b33f56fd3422a719dbdaa8afe"

  url "https://github.com/bharathkrishnan/hud/releases/download/v#{version}/HUD-#{version}.zip"
  name "HUD"
  desc "Wi-Fi diagnostics for the macOS menu bar"
  homepage "https://bharathkrishnan.github.io/hud/"

  depends_on macos: :sonoma

  app "HUD.app"

  zap trash: "~/Library/Preferences/com.bkrishnan.hud.plist"
end
