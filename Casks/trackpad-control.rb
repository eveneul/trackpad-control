cask "trackpad-control" do
  version "0.2"
  sha256 "08726c1a17cbce9d78a45cb8db5d161effe7763db918eca1f75cbfcf45c3d9f5"

  url "https://github.com/eveneul/trackpad-control/archive/refs/tags/v#{version}.tar.gz"
  name "Trackpad Control"
  desc "Adjust brightness and volume or run actions with trackpad gestures"
  homepage "https://github.com/eveneul/trackpad-control"

  depends_on arch: :arm64
  depends_on macos: :sonoma

  # 완성된 앱 대신 소스를 받아 이 맥에서 빌드하고 서명한다
  installer script: {
    executable: "trackpad-control-#{version}/install.sh",
    args:       ["--no-open"],
  }

  # delete:는 관리자 암호를 요구하므로 일반 권한으로 지운다
  uninstall quit:   "com.eveneul.trackpad-control",
            script: {
              executable: "/bin/rm",
              args:       ["-rf", "/Applications/TrackpadControl.app"],
            }

  zap trash: "~/Library/Preferences/com.eveneul.trackpad-control.plist"

  caveats <<~EOS
    Command Line Tools가 필요합니다: xcode-select --install
    앱 열기: open /Applications/TrackpadControl.app
  EOS
end
