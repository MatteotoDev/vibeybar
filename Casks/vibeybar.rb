cask "vibeybar" do
  version "1.6"
  sha256 "8c10be88db549c32d3619960fe0311404609e31f500389b165a87e349a85fd18"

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
