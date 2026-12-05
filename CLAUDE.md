# nix-home

fourside の個人用 home-manager 構成。WSL で普段使う CLI ツールを宣言的に管理する。
業務用のマシンでは、非公開の別リポジトリがこの flake を input として読み込み、
`homeManagerModules.default` に業務用のツールを足して使う。単独の環境では
`homeConfigurations.fourside` をそのまま使う。

このファイルは `flake.nix` / `home.nix` のコメントからは読み取れない背景・前提・
運用を記録する（ファイル内コメントと重複する内容は書かない）。

## このリポジトリの役割と境界（なぜこの構成なのか）

Nix(home-manager) で管理するのは「**安定した単一用途のユーザー CLI**」だけ。
次のものは **意図的に Nix 管理外** にしている:

- **言語ランタイム (node 等)** → `fnm`(.nvmrc 用) と `mise` が管理。
  Nix には `node` を入れない（供給源が増えて解決が壊れるため）。
- **python 本体** → `uv` が per-project で解決する（`uv` 自体は Nix 管理）。
  `/usr/bin/python3` は消せないので Nix に入れても二重化するだけで固定にならない。
  さらに `~/.nix-profile/bin` は `/usr/bin` より前なので、PATH から
  `python3.14 → python3.13 → … → python3` の順に名前で探すツールのランチャ
  （gcloud など）が黙って nix 側の python に切り替わる。
- **更新の速い npm 製 AI CLI**（codex / gemini / copilot / ccusage / difit / agent-browser）
  → 別の npm バンドル（package.json + lock）で管理。
  nixpkgs は追従が遅すぎるので意図的に除外（専用 flake を使うほどでもない）。
  agent-browser は nixpkgs にも入っているが、2026-09-07 時点で npm の 0.36.0 に対して
  0.27.0（24 リリース・約 4 か月遅れ）。直近 60 日に 14 リリース出る速度なのでバンドル側に置く。
  操作対象の Chrome は `agent-browser install` が `~/.agent-browser` へ展開する 185 MB の
  Chrome for Testing で、nix にも lockfile にも入らない。起動には apt 側の共有ライブラリが
  要る（`agent-browser install --with-deps` が t64 改名を判定して入れる）。
- **docker daemon** → システムサービス（root/cgroups//var/lib/docker）なので Nix 管理外。
  apt の docker-ce を使う。nixpkgs にパッケージ自体はあるが、非 NixOS の home-manager は
  システムユニットを置けない。rootless なら user ユニットで宣言的にできるものの、
  80/443 を publish する compose があると sysctl の緩和が要り、setuid の `newuidmap` も
  apt 依存が残る。

判断軸: 「安定したユーザー CLI は Nix / ランタイム・速い npm CLI・システムサービスは別管理」。

例外として GUI アプリの Obsidian を Nix で入れ、WSLg で動かしている（2026-12-03）。
用途は `~/dev/*-wiki` のビューワ。Windows 版で `\\wsl.localhost` 越しに vault を開くと
`EISDIR: illegal operation on a directory, watch` で読み込みに失敗するため、vault と同じ
Linux 側で動かす必要がある。unfree なので `flake.nix` で名前を挙げて許可している。
この flake を取り込む側も、自分の pkgs で `lib.allowedUnfree` を許可する必要がある。

自前のラッパコマンドは `.bashrc` の関数ではなく `modules/` の `writeShellScriptBin`
で足す。`.bashrc` の関数は非対話シェルから見えないので、dash から起動される
process-compose の各プロセス・スクリプト・コーディングエージェントの Bash から呼べない。
エイリアスや `READLINE_LINE` を書き換える関数のように、シェルの中でしか動かない定義は
`modules/bashrc.nix` が置く断片 `~/.config/bash/nix-home.sh` に書く。業務用の構成も
同じ形で `~/.config/bash/nix-config.sh` を置く。

## 環境（リポジトリからは読めない前提）

- WSL2 Ubuntu 26.04 LTS (resolute / `x86_64-linux`)、WSL 本体 2.7 系、
  **single-user Nix（daemon なし）**、nix 2.35 系。
- **systemd が PID1 として動いている。** 26.04 の WSL イメージは `[boot] systemd=true` と
  ユーザー既定を書いた `/etc/wsl.conf` を最初から同梱しているので、有効化作業は要らない。
  22.04 には無かった前提なので、古い手順書と食い違う。
- ログインシェルは **bash**。`~/.bashrc` は **home-manager では管理しない**。
  2026-08-05 に改めて検討して見送った。`programs.bash` を有効にすると `.bashrc` に加えて
  `.bash_profile` と `.profile` も生成物に置き換わり、Nix インストーラが `.profile` に
  足した `nix.sh` の source が消える。`nix` が壊れると `home-manager switch` で直すことも
  できなくなる。得るものが数年に一度のディストロ移行の省力化に留まる一方、日常の
  `.bashrc` 編集がすべて switch 経由になるため、割に合わないと判断した。
- **秘密は `~/.config/secrets.env`（mode 600・nix / git 管理外）に分離**し、
  `.bashrc` から存在ガード付きで source している。平文の秘密が設定ファイルに
  散らばっているより 1 箇所に集まっているほうがローテートしやすいため。
- `~/.bashrc` 側に手で入れてある関連設定:
  - **nix.sh + hm-session-vars.sh を source する「保険」ブロック**。
    理由は 2 つ。`~/.profile` は Nix インストーラが追記した `nix.sh` の source より
    **手前で** `.bashrc` を読むので、`.bashrc` の実行時点ではまだ Nix パスが無い。
    加えて対話非ログインシェルはそもそも `.profile` を読まない。
  - nvm 初期化を `eval "$(fnm env --use-on-cd --shell bash)"` に置換。
  - mise を Nix 版（PATH 解決の bare `mise`）で `activate`。
  - 末尾で `~/.config/bash/nix-home.sh` と `~/.config/bash/nix-config.sh` を存在ガード付きで
    source する 2 行。新しい環境では `.bashrc` にこの 2 行を手で足す。
- 落とし穴: `nix.sh` は環境変数 `USER` が無いと本体を丸ごと skip する。
  クリーンシェルの検証は `env -i HOME=$HOME USER=fourside TERM=$TERM bash -li` で行うこと。
- `fnm default` は node 26 系の最新（2026-11-12 時点で 26.13.1）。
  `.nvmrc` プロジェクトの初回 cd 時は `fnm install` が要る。mise は deno 2.7 系。
- **Windows 側に依存しているもの**（ディストロを作り直しても残るが、Windows を
  再セットアップしたら手当てが要る）:
  - トースト通知は Windows Terminal **Preview** の AppUserModelId を借りている。
    安定版へ乗り換えたら `modules/notify.nix` の ID も差し替える。
  - Zed（Windows アプリ）の配色は自作テーマ `LCARS` / `LCARS Sciences`。正本は
    `zed/lcars.json`、Zed が読むのは `%APPDATA%\Zed\themes\lcars.json`。
    **switch では配られない**ので、編集したら
    `cp zed/lcars.json /mnt/c/Users/<Windows ユーザー名>/AppData/Roaming/Zed/themes/` で手で配る。
    ユーザーテーマ置き場なので拡張の登録は要らない。activation script で `/mnt/c` へ
    配ることはできるが、ロールバックも GC も効かない片道コピーになるので見送った。

## 運用

- 単独の環境での反映: `home-manager switch --flake ~/dev/nix-home#fourside`
- 一括更新: `nix flake update` → switch。取り込む側は、こちらを push した後に
  `nix flake update personal` で追従する。
- **git footgun**: 新規ファイルは **switch 前に `git add`** すること。
  flake は未トラッキングのファイルを無視する（追跡済みファイルの未コミット編集は反映される）。
- **herdr の通知音**: `~/.config/herdr/config.toml` の `[ui.sound] enabled` が `true` で
  ないと完全に無音になる。このファイルは nix 管理外の手書き資産なので、失うと
  再設定が要る。加えて **再生コマンドを後から入れた場合はサーバの再起動が必要**。
  `herdr server reload-config` では復旧しない。プレイヤーの有無を起動時に判定して
  抱え込むため、それより後に `paplay` を入れても認識されない。
  `herdr server stop` は実行中のペインを落とすので、エージェントを走らせているときは避ける。
- **herdr の版上げは switch だけでは完結しない**: サーバは旧版のプロセスとして走り続けるので、
  protocol が変わる版上げでは新しいクライアントが `protocol_mismatch` で拒まれる。
  `herdr` の attach も `herdr agent list` のような CLI も、ペイン内のエージェントが skill 経由で
  呼ぶ herdr コマンドも、`herdr server stop` → `herdr` でサーバを作り直すまで全部失敗する。
  stop は実行中のペインを全部落とすので、エージェントが全部 idle のときに行う。
  idle かどうかは switch の前に確認する。switch 後に確認したいときは、GC されるまで残っている
  旧版の store path（`/nix/store/…-herdr-0.8.2/bin/herdr agent list`）を直接呼ぶ。
  `[experimental] pane_history` と既定で有効な native agent session restore により、
  画面内容と Claude / Codex の会話は再起動後に復元されるが、プロセス自体は死ぬ。
  ペインを落とさずにサーバを差し替える live handoff は `herdr update --handoff` が入口で、
  Nix 管理では `herdr update` 自体が無効なので使えない。生の `herdr server live-handoff`
  サブコマンドは両版にあるが試していない。0.8.2 → 0.9.0 は endpoint generation 1 への
  一度きりの版上げで、公式ドキュメントも stop が要ると明記している。
- **process-compose の配色**は `modules/` 側で管理している。`xdg.configFile` は nix ストアへの
  読み取り専用シンボリックリンクなので、**TUI 内から設定を変えても保存できない**。
  変更は nix 側を編集して switch。シェル補完は入れていない（`.bashrc` を管理しない方針との
  兼ね合いで見送り。2026-07-31）。
