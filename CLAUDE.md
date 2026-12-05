# nix-home

fourside の個人用 home-manager 構成。WSL で普段使う CLI ツールを宣言的に管理する。
業務用のマシンでは、非公開の別リポジトリがこの flake を input として読み込み、
`homeManagerModules.default` に業務用のツールを足して使う。単独の環境では
`homeConfigurations.fourside` をそのまま使う。

このファイルには、`flake.nix` / `home.nix` / `modules/` のコメントから読み取れない
背景・前提・運用だけを書く。

## 何を Nix で管理するか

判断軸: 安定したユーザー CLI は Nix で管理する。言語ランタイム、更新の速い npm 製 CLI、
システムサービスは別の手段で管理する。

- **node などの言語ランタイム**は `mise` と、.nvmrc を読む `fnm` が管理する。Nix にも入れると
  供給源が増えて解決が壊れる。
- **python 本体**は `uv` が per-project で解決する。`/usr/bin/python3` は消せないので、
  Nix に入れても二重化するだけで固定にはならない。さらに `~/.nix-profile/bin` は
  `/usr/bin` より前にあるので、`python3.14 → python3.13 → … → python3` の順に名前で探す
  gcloud などのランチャが、黙って nix 側の python に切り替わる。
- **更新の速い npm 製 AI CLI**（codex / gemini / copilot / ccusage / difit / agent-browser）は
  package.json と lock を持つ別の npm バンドルで管理する。nixpkgs の追従が遅すぎるため。
  agent-browser は nixpkgs にもあるが、数か月遅れる。
- **docker daemon** は apt の docker-ce を使う。非 NixOS の home-manager はシステムユニットを
  置けない。rootless なら user ユニットで宣言できるが、80/443 を publish する compose に
  sysctl の緩和が要り、setuid の `newuidmap` は apt 依存のまま残るので見送った。
- 例外として、GUI アプリの Obsidian を Nix で入れて WSLg で動かしている。

自前のラッパコマンドは `.bashrc` の関数ではなく `modules/` の `writeShellScriptBin` で足す。
`.bashrc` の関数は非対話シェルから見えないので、process-compose の各プロセス・スクリプト・
コーディングエージェントの Bash から呼べない。エイリアスや `READLINE_LINE` を書き換える関数の
ようにシェルの中でしか動かない定義は、`modules/bashrc.nix` が置く `~/.config/bash/nix-home.sh`
に書く。業務用の構成は同じ形で `~/.config/bash/nix-config.sh` を置く。

## 環境

- WSL2 の Ubuntu 26.04 LTS、`x86_64-linux`。Nix は daemon の無い **single-user** でインストールしてある。
  systemd が PID1 として動いている。
- ログインシェルは bash。**`~/.bashrc` は home-manager で管理しない。**
  `programs.bash` を有効にすると `.bash_profile` と `.profile` も生成物に置き換わり、
  Nix インストーラが `.profile` に足した `nix.sh` の source が消える。`nix` が壊れると
  `home-manager switch` で直すこともできなくなる。
- 秘密は nix と git の外の `~/.config/secrets.env` に mode 600 で置き、`.bashrc` から読む。
  nix の設定ファイルに秘密を書かない。
- 新しい環境で `~/.bashrc` に手で入れるもの:
  - `nix.sh` と `hm-session-vars.sh` を source するブロック。`~/.profile` は `nix.sh` の
    source より手前で `.bashrc` を読み、対話非ログインシェルは `.profile` を読まないので、
    `.bashrc` の時点では Nix のパスがまだ無い。
  - `fnm env --use-on-cd` と `mise activate` の eval。
  - `~/.config/bash/nix-home.sh` と `~/.config/bash/nix-config.sh` を存在ガード付きで
    source する 2 行。
- クリーンシェルの検証は `env -i HOME=$HOME USER=fourside TERM=$TERM bash -li` で行う。
  `nix.sh` は環境変数 `USER` が無いと本体を丸ごと skip する。
- Windows 側の Zed のテーマの正本は `zed/lcars.json`。**switch では配られない**ので、
  編集したら `cp zed/lcars.json /mnt/c/Users/<Windows ユーザー名>/AppData/Roaming/Zed/themes/`
  で手で配る。activation script で `/mnt/c` へ配る案は、ロールバックも GC も効かない
  片道コピーになるので見送った。

## 運用

- 単独の環境での反映: `home-manager switch --flake ~/dev/nix-home#fourside`
- 一括更新: `nix flake update` → switch。取り込む側は、こちらを push した後に
  `nix flake update personal` で追従する。
- **新規ファイルは switch 前に `git add` する。** flake は未トラッキングのファイルを無視する。
  追跡済みファイルの未コミット編集は反映される。
- **herdr の版上げは switch だけでは完結しない。** サーバは旧版のまま走り続け、protocol が
  変わる版上げでは attach も `herdr agent list` などの CLI も `protocol_mismatch` で失敗する。
  `herdr server stop` → `herdr` でサーバを作り直す必要があり、stop は実行中のペインを
  全部落とす。エージェントが全部 idle かを switch の前に確かめる。switch 後に確かめるときは、
  GC されるまで残る旧版の store path の `bin/herdr agent list` を直接呼ぶ。画面内容と
  Claude / Codex の会話は再起動後に復元されるが、プロセスは死ぬ。
  Nix 管理では `herdr update --handoff` が使えない。
- **herdr の通知音**は nix 管理外の `~/.config/herdr/config.toml` の `[ui.sound] enabled` が
  `true` でないと鳴らない。再生コマンドを後から入れた場合は `herdr server reload-config`
  では足りず、サーバの再起動が要る。プレイヤーの有無を起動時に判定するため。
- process-compose の設定は nix ストアへの読み取り専用シンボリックリンクなので、TUI の中から
  変えても保存できない。nix 側を編集して switch する。
