{ pkgs, ... }:
let
  # 端末から切り離して起動する。そのまま起動すると端末を占有して Electron のログを
  # 流し続け、端末やペインを閉じると Obsidian も道連れに終了する。
  obs = pkgs.writeShellScriptBin "obs" ''
    ${pkgs.util-linux}/bin/setsid ${pkgs.obsidian}/bin/obsidian "$@" > /dev/null 2>&1 &
  '';
in
{
  home.packages = [
    # LLM が書く wiki のビューワ。WSLg で起動する。Windows 版から
    # \\wsl.localhost 越しに vault を開くと、ファイル監視が EISDIR で失敗して読み込めない。
    pkgs.obsidian
    obs
  ];
}
