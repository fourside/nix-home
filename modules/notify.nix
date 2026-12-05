{ pkgs, ... }:
let
  # PowerShell に渡す本文は base64 で運ぶ。argv 経由だと日本語 Windows の
  # ANSI コードページ (CP932) として解釈され、UTF-8 の日本語が化ける。
  # wsl-notify-send.exe を使わないのも同じ理由。あちらは渡し方では直せない。
  toast = pkgs.writeShellScriptBin "notify-send" ''
    set -u

    summary=""
    body=""

    # libnotify の notify-send 互換。値を取るオプションは引数ごと読み飛ばす。
    # 既存の alert alias が --urgency と -i を付けて呼ぶため。
    while [ $# -gt 0 ]; do
      case "$1" in
        -u|--urgency|-i|--icon|-t|--expire-time|-c|--category|-h|--hint|-a|--app-name)
          shift; [ $# -gt 0 ] && shift || true ;;
        --*=*|-*) shift ;;
        *)
          if [ -z "$summary" ]; then summary="$1"; else body="$body$1"; fi
          shift ;;
      esac
    done

    [ -n "$summary" ] || summary="''${WSL_DISTRO_NAME:-WSL}"
    [ -n "$body" ] || body="''${WSL_DISTRO_NAME:-WSL}"

    t64=$(printf '%s' "$summary" | ${pkgs.coreutils}/bin/base64 -w0)
    b64=$(printf '%s' "$body" | ${pkgs.coreutils}/bin/base64 -w0)

    # 未登録の AppId からのトーストは Windows 11 が黙って捨てるので、登録済みの
    # ものを借りる。通知センターにはここで指定したアプリ名が出る。自前の名前に
    # したければ HKCU への AppUserModelId 登録が要るが、そこまではしていない。
    # Terminal Preview を使わなくなったら、この ID も差し替えが要る。
    exec powershell.exe -NoProfile -Command "
      \$ErrorActionPreference = 'Stop'
      \$t = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('$t64'))
      \$b = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('$b64'))
      [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType=WindowsRuntime] | Out-Null
      [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom, ContentType=WindowsRuntime] | Out-Null
      \$x = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
      \$n = \$x.GetElementsByTagName('text')
      \$n.Item(0).AppendChild(\$x.CreateTextNode(\$t)) | Out-Null
      \$n.Item(1).AppendChild(\$x.CreateTextNode(\$b)) | Out-Null
      \$id = 'Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe!App'
      [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier(\$id).Show([Windows.UI.Notifications.ToastNotification]::new(\$x))
    " > /dev/null
  '';
in
{
  home.packages = [ toast ];
}
