{ pkgs, ... }:
let
  # 名前を借りているのは、呼び出し側がこの名前を直に持っているため。~/.bashrc は
  # nix 管理外で、そこに BROWSER の値と open の別名として書かれている。元にした
  # wslu は開発が終了し、nixpkgs からも Ubuntu 26.04 の apt からも消えた。
  #
  # 対象は argv ではなく base64 で運ぶ。argv 経由だと日本語 Windows の ANSI
  # コードページとして解釈されて非 ASCII のパスが化け、URL のクエリの & や
  # 引用符が PowerShell のコマンドラインとして切れる。
  wslview = pkgs.writeShellScriptBin "wslview" ''
    set -eu

    if [ $# -ne 1 ]; then
      echo "usage: wslview <url|path>" >&2
      exit 1
    fi

    # 実体のあるものは Windows 側から辿れる形に直す。それ以外はそのまま渡し、
    # 既定のブラウザなり関連付けなりに解決させる。
    if [ -e "$1" ]; then
      target=$(wslpath -w "$1")
    else
      target="$1"
    fi

    u64=$(printf '%s' "$target" | ${pkgs.coreutils}/bin/base64 -w0)

    exec powershell.exe -NoProfile -Command "
      \$u = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('$u64'))
      Start-Process -FilePath \$u
    " > /dev/null
  '';
in
{
  home.packages = [ wslview ];
}
