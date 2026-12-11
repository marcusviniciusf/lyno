# Draft cask for a personal tap (marcusviniciusf/homebrew-tap). Do not publish until checked.
#
# Homebrew removed `--no-quarantine` and is phasing out casks that fail Gatekeeper.
# Entrelinha is not notarized, so the owner must confirm current Homebrew policy before
# publishing this cask. The checksum is filled from the release checksums.txt.
cask "entrelinha" do
  version "0.1.0"
  sha256 "TODO"

  url "https://github.com/marcusviniciusf/entrelinha/releases/download/v#{version}/Entrelinha-#{version}.dmg"
  name "Entrelinha"
  desc "Private writing assistant for Brazilian Portuguese and English"
  homepage "https://github.com/marcusviniciusf/entrelinha"

  app "Entrelinha.app"

  caveats <<~EOS
    Entrelinha is not notarized. On first launch, allow it in
    System Settings > Privacy & Security, then grant Accessibility.
  EOS
end
