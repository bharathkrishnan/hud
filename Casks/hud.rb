cask "hud" do
  version "1.0.1"
  sha256 "95d7428fbc329134e4a83307b345dfc6fd1e2fb221509930fc269634998b9194"

  url "https://github.com/bharathkrishnan/hud/releases/download/v#{version}/HUD-#{version}.zip"
  name "HUD"
  desc "Wi-Fi diagnostics for the macOS menu bar"
  homepage "https://bharathkrishnan.github.io/hud/"

  depends_on macos: :sonoma

  app "HUD.app"

  zap trash: "~/Library/Preferences/com.bkrishnan.hud.plist"
end
