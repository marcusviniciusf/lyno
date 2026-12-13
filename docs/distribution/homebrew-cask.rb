# Draft cask for a personal tap (marcusviniciusf/homebrew-tap). Do not publish until checked.
#
# Homebrew removed `--no-quarantine` and is phasing out casks that fail Gatekeeper.
# Lyno is not notarized, so the owner must confirm current Homebrew policy before
# publishing this cask. The checksum is filled from the release checksums.txt.
cask "lyno" do
  version "0.1.0"
  sha256 "TODO"

  url "https://github.com/marcusviniciusf/lyno/releases/download/v#{version}/Lyno-#{version}.dmg"
  name "Lyno"
  desc "Private writing assistant for Brazilian Portuguese and English"
  homepage "https://github.com/marcusviniciusf/lyno"

  app "Lyno.app"

  caveats <<~EOS
    Lyno is not notarized. On first launch, allow it in
    System Settings > Privacy & Security, then grant Accessibility.
  EOS
end
