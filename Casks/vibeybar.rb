cask "vibeybar" do
  version "1.6"
  sha256 "7d7536cc16ca4013a24fb7d2473ca13517918dbf6021c88a70f8fad51bb25f36"

  url "https://github.com/MatteotoDev/vibeybar/releases/download/v#{version}/VibeyBar.dmg"
  name "VibeyBar"
  desc "Touch Bar dashboard for Claude and ChatGPT"
  homepage "https://github.com/MatteotoDev/vibeybar"

  depends_on macos: ">= :ventura"

  app "VibeyBar.app"

  uninstall launchctl: "com.devbar.pro",
            quit:      "com.vibeybar.app"

  zap trash: "~/.devbar"

  caveats "VibeyBar is not notarized. If macOS blocks it, use System Settings, Privacy & Security, Open Anyway."
end
