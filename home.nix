{ pkgs, ... }:
{
  # 別の flake からモジュールとしても取り込まれる。ユーザー名やホームディレクトリのような
  # 環境ごとの値はここに書かず、flake.nix 側で与える。

  # ツール固有の設定が嵩むものは modules/ に切り出す。
  # 分割したファイルは switch 前に git add が要る (flake は未トラッキングを無視する)。
  imports = [
    ./modules/process-compose.nix
    ./modules/notify.nix
    ./modules/clip.nix
    ./modules/wslview.nix
    ./modules/obsidian.nix
    ./modules/git-picker.nix
    ./modules/bashrc.nix
  ];

  # home-manager 自身を CLI として使えるようにする。
  programs.home-manager.enable = true;

  # switch のたびに未読ニュース件数を通知させない。notify-send を PATH に
  # 置いたことで既定の notify がトーストとして出るようになったため。
  # 抑止するのは通知だけで、内容は home-manager news でいつでも読める。
  news.display = "silent";

  # Nix 自体の設定 (~/.config/nix/nix.conf) を宣言的に管理する。
  # nix.settings は nix.package (nix 本体) の指定を要求し管理範囲が広がるため、
  # 設定ファイルだけを管理する xdg.configFile を使う。
  xdg.configFile."nix/nix.conf".text = ''
    experimental-features = nix-command flakes
  '';

  # Nix プロファイル配下のフォントを fontconfig に見せる。これが無いと
  # home.packages で入れたフォントを Chrome のようなシステム側のアプリが拾えない。
  fonts.fontconfig.enable = true;

  # このリポジトリはパッケージ供給に専念する。
  # シェル初期化 (.bashrc) は既存のカスタム設定を尊重し home-manager では管理しない。
  home.packages = [
    # 安定した単体ツール
    pkgs.git # 本体のみ。~/.gitconfig は既存のものをそのまま使う
    pkgs.gh
    pkgs.jq
    pkgs.yq-go # yq (mikefarah 版)。jq の YAML 版で、k8s の manifest 操作に使う
    pkgs.yq-go # yq (mikefarah 版)。jq の YAML 版で、k8s の manifest 操作に使う
    pkgs.yq-go # yq (mikefarah 版)。jq の YAML 版で、k8s の manifest 操作に使う
    pkgs.fd # find の高速版。rg と対で「ファイル名検索」をエージェントが使う
    pkgs.ast-grep # 構文木ベースの grep/refactor
    pkgs.tig
    pkgs.delta # git config から `delta` (コマンド名) で参照されている
    # 動画・音声の変換。yt-dlp が映像と音声の結合に使う。
    # yt-dlp 自体は更新が速いので Nix ではなく `uv tool` で入れている。
    # ffplay も入るが、herdr は paplay を先に探すので通知音の経路は変わらない。
    pkgs.ffmpeg
    pkgs.peco
    # 動画・音声の変換。yt-dlp が映像と音声の結合に使う。
    # yt-dlp 自体は更新が速いので Nix ではなく `uv tool` で入れている。
    # ffplay も入るが、herdr は paplay を先に探すので通知音の経路は変わらない。
    pkgs.ffmpeg
    pkgs.ripgrep # rg。コーディングエージェント用途
    pkgs.herdr # コーディングエージェントを pane で多重化する tmux 系ターミナルマルチプレクサ
    # herdr の通知音のために置く。単体では使わないので消さないこと。
    # herdr は音を自前で鳴らさず paplay / aplay / ffplay を探して呼ぶ。
    # プロジェクトの make タスクを叩くために置く。
    # ネイティブモジュールをビルドする gcc はシステムの glibc に対して
    # リンクさせたいので apt のまま残す。
    pkgs.gnumake
    pkgs.zip
    pkgs.unzip

    # WSL には ALSA の PCM デバイスが無く、WSLg の音声実装が PulseAudio なので
    # paplay しか成立しない。音源が mp3 なので aplay は形式の面でも使えない。
    # 鳴らすには ~/.config/herdr/config.toml の [ui.sound] enabled も true にする。
    # プレイヤーはサーバ起動時に探すので、後から入れたらサーバの再起動が要る。
    pkgs.pulseaudio

    # docker の TUI。native docker には Docker Desktop のような GUI が無く、
    # コンテナ単位の状態確認・ログ・再起動をここで賄う。
    pkgs.lazydocker

    # k8s
    pkgs.kubectl
    pkgs.kubie # context/namespace の切り替えをサブシェルに閉じ込め、本番への誤操作を防ぐ
    pkgs.k9s # k8s の TUI。調査用で、本番では --readonly で起動する
    pkgs.argocd # ArgoCD の CLI。サーバとの minor のズレに寛容なので nixpkgs の版に任せる

    # ランタイムマネージャ本体の版を Nix で固定する。
    # 言語ランタイム (node 等) の管理は引き続き各ツールが行う。
    pkgs.mise
    pkgs.fnm # nvm の置き換え。.nvmrc 互換
    pkgs.uv # python のランタイムと venv を per-project で解決する
    # k8s
    pkgs.kubectl
    pkgs.kubie # context/namespace の切り替えをサブシェルに閉じ込め、本番への誤操作を防ぐ
    pkgs.k9s # k8s の TUI。調査用で、本番では --readonly で起動する
    pkgs.argocd # ArgoCD の CLI。サーバとの minor のズレに寛容なので nixpkgs の版に任せる


    # k8s
    pkgs.kubectl
    pkgs.kubie # context/namespace の切り替えをサブシェルに閉じ込め、本番への誤操作を防ぐ
    pkgs.k9s # k8s の TUI。調査用で、本番では --readonly で起動する
    pkgs.argocd # ArgoCD の CLI。サーバとの minor のズレに寛容なので nixpkgs の版に任せる

    # ヘッドレスブラウザのスクリーンショットに日本語を出すために置く。
    # この WSL には日本語をカバーするフォントが無く、フォールバックが DejaVu Sans に
    # なるので、入れないと日本語のページが豆腐で埋まって実物と別物の絵になる。
    pkgs.noto-fonts-cjk-sans
    # Obsidian の本文を明朝体で表示するために置く。WSLg のアプリは fontconfig しか
    # 見ないので、Windows 側の游明朝などは使えない。
    pkgs.noto-fonts-cjk-serif
  ];
}
