# Homebrew formula for vibe. Lives in SyaugiAlkaf/homebrew-tap.
# Head-only strategy: builds from source on every install, so pushing to
# main + `brew upgrade --fetch-HEAD SyaugiAlkaf/tap/vibe` pulls the latest.
class Vibe < Formula
  desc "macOS notch app for terminal-native Claude Code users"
  homepage "https://github.com/SyaugiAlkaf/vibe"
  head "https://github.com/SyaugiAlkaf/vibe.git", branch: "main"
  license "MIT"

  depends_on :macos => :sonoma
  depends_on xcode: ["15.0", :build]

  def install
    system "swift", "build", "-c", "release", "--disable-sandbox"
    bin.install ".build/release/Vibe"      => "vibe"
    bin.install ".build/release/VibeApp"   => "VibeApp"
    bin.install ".build/release/VibeHooks" => "VibeHooks"
    bin.install ".build/release/VibeSetup" => "VibeSetup"
  end

  def caveats
    <<~EOS
      Get started:

        vibe start             # launch the notch app in the background
        vibe install           # wire hooks into ~/.claude/settings.json
        vibe doctor            # verify everything's connected

      Grant Accessibility permission on first launch so global hotkeys
      can fire from inside tmux:

        System Settings → Privacy & Security → Accessibility → VibeApp

      For jump-to-tmux to work, set @cwd on every pane — see README.

      To remove cleanly:

        vibe uninstall         # restore settings.json byte-perfect
        vibe stop              # terminate the app
    EOS
  end

  test do
    system "#{bin}/vibe", "help"
  end
end
