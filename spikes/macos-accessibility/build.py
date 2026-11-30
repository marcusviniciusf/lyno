"""Build the local diagnostic. Does not launch it or grant permissions."""
from pathlib import Path
import plistlib
import subprocess

root = Path(__file__).resolve().parents[2]
contents = root / "work/Entrelinha.app/Contents"
for path in [contents / "MacOS", contents / "Resources", root / "work/Entrelinha.iconset", root / "assets"]:
    path.mkdir(parents=True, exist_ok=True)

def run(*args):
    subprocess.run(["rtk", "proxy", *args], cwd=root, check=True)

run("swift", "spikes/macos-accessibility/generate-icon.swift")
run("iconutil", "-c", "icns", "work/Entrelinha.iconset", "-o", str(contents / "Resources/Entrelinha.icns"))
run("swiftc", "spikes/macos-accessibility/main.swift", "spikes/macos-accessibility/Settings.swift", "spikes/macos-accessibility/Language.swift", "spikes/macos-accessibility/Permission.swift", "spikes/macos-accessibility/ReviewCore.swift", "spikes/macos-accessibility/OpenCodeReview.swift", "spikes/macos-accessibility/NativeReview.swift", "-o", str(contents / "MacOS/Entrelinha"), "-framework", "AppKit", "-framework", "ApplicationServices")
(contents / "Info.plist").write_bytes(plistlib.dumps({
    "CFBundleIdentifier": "dev.entrelinha.accessibility-probe",
    "CFBundleExecutable": "Entrelinha", "CFBundleName": "Entrelinha",
    "CFBundleDisplayName": "Entrelinha", "CFBundlePackageType": "APPL",
    "CFBundleVersion": "6", "CFBundleShortVersionString": "0.0.6",
    "CFBundleDevelopmentRegion": "en", "CFBundleLocalizations": ["en", "pt"],
    "NSHighResolutionCapable": True, "CFBundleIconFile": "Entrelinha.icns"
}))
run("codesign", "--force", "--sign", "-", str(contents.parent))
run("codesign", "--verify", "--strict", str(contents.parent))
print(contents.parent)
