{ pkgs, ... }:
let
  # clip.exe には直接渡さない。BOM の無い入力を UTF-16 と見なすかどうかの判定が
  # ヒューリスティックで、短い日本語だけの入力では外れて ANSI コードページ扱いに
  # なり化ける。BOM を付けると判定は通るが、BOM 自体が本文の先頭の文字として
  # 貼り付けに残る。
  # 本文は argv ではなく一時ファイルで渡す。argv 経由には Windows のコマンドライン長
  # の上限があり、ファイルやコマンド出力を丸ごと貼れない。
  clip = pkgs.writeShellScriptBin "clip" ''
    set -eu

    tmp=$(${pkgs.coreutils}/bin/mktemp)
    trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
    ${pkgs.coreutils}/bin/cat > "$tmp"

    # 空入力ではクリップボードを空にする。Set-Clipboard は空文字列を受け取らないが、
    # 空入力に変換は要らないのでこの経路だけ clip.exe に任せる。
    if [ ! -s "$tmp" ]; then
      clip.exe < /dev/null
      exit 0
    fi

    powershell.exe -NoProfile -Command "
      Set-Clipboard -Value ([IO.File]::ReadAllText('$(wslpath -w "$tmp")', [Text.Encoding]::UTF8))
    " > /dev/null
  '';

  # クリップボードの画像を一時ファイルに保存し、そのパスを出力する。
  # 画像を受け取れる CLI へパスで渡すために使う。
  clipimg = pkgs.writeShellScriptBin "clipimg" ''
    tmp=$(${pkgs.coreutils}/bin/mktemp --suffix=.png)
    wpath=$(wslpath -w "$tmp")
    powershell.exe -NoProfile -Command "(Get-Clipboard -Format Image).Save('$wpath')" 2>/dev/null \
      && echo "$tmp" || { ${pkgs.coreutils}/bin/rm -f "$tmp"; echo "no image on clipboard" >&2; exit 1; }
  '';
in
{
  home.packages = [ clip clipimg ];
}
