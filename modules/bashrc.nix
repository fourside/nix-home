{ pkgs, ... }:
{
  # ~/.bashrc は管理しないので、シェルの中でしか動かない定義だけをこの断片に置き、
  # ~/.bashrc から source してもらう。コマンドにできるものは modules/ のコマンドにする。
  # 対話シェルの前提で書いている。bind は行編集の無いシェルではエラーになる。
  xdg.configFile."bash/nix-home.sh".text = ''
    alias dc='docker compose'
    alias lzd='lazydocker'

    export BROWSER=wslview
    alias open=wslview

    # 選んだ履歴を実行せずにコマンドラインへ置くので、関数として READLINE_LINE を書き換える。
    peco_select_history() {
      local selection cmd
      selection=$(
        history | tac \
          | ${pkgs.peco}/bin/peco --initial-filter=Fuzzy \
                 --query "$READLINE_LINE" \
                 --prompt 'history> '
      ) || return
      cmd=$(
        sed -E 's/^[[:space:]]*[0-9]+\*?[[:space:]]+([0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]][0-9]{2}:[0-9]{2}:[0-9]{2}[[:space:]]+)?//' \
          <<<"$selection"
      )
      if [[ -n $cmd ]]; then
        READLINE_LINE=$cmd
        READLINE_POINT=''${#cmd}
      fi
    }
    bind -x '"\C-r": peco_select_history'
  '';
}
