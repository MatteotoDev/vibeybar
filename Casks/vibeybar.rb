cask "vibeybar" do
  version "1.6"
  sha256 "ad92b88f3f2d8b52226ddf272fe38bd490ffb58f00245fe19261e681ee38214b"

  url "https://github.com/Matteotoberl/vibeybar/releases/download/v#{version}/VibeyBar.dmg"
  name "VibeyBar"
  desc "Touch Bar dashboard for Claude and ChatGPT"
  homepage "https://github.com/Matteotoberl/vibeybar"

  depends_on macos: ">= :ventura"

  app "VibeyBar.app"

  uninstall launchctl: "com.devbar.pro",
            quit:      "com.vibeybar.app"

  zap trash: "~/.devbar"

  caveats "VibeyBar is not notarized. If macOS blocks it, use System Settings, Privacy & Security, Open Anyway."
end
