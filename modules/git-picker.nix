{ pkgs, ... }:
let
  git = "${pkgs.git}/bin/git";
  peco = "${pkgs.peco}/bin/peco";

  gb = pkgs.writeShellScriptBin "gb" ''
    branch=$(${git} branch --format='%(refname:short)' | uniq | ${peco})
    if [ -n "$branch" ]; then
        ${git} switch "$branch"
    fi
  '';

  gbd = pkgs.writeShellScriptBin "gbd" ''
    current=$(${git} branch --show-current 2>/dev/null) || {
      echo "Not inside a Git repository" >&2
      exit 1
    }

    protected="develop|main|master"

    targets=$(
      ${git} branch --format="%(refname:short)" \
      | grep -vE "^(''${current}|''${protected})$" \
      | ${peco} --prompt='Delete branches (Ctrl-Space mark, Enter confirm) > '
    ) || exit 1

    [[ -z $targets ]] && exit 0

    echo "$targets" | xargs -r -n1 ${git} branch -d
  '';

  # 開く先は Windows 側の VS Code。code は Windows の PATH から WSL に入ってくる。
  gw = pkgs.writeShellScriptBin "gw" ''
    main=$(${git} worktree list --porcelain 2>/dev/null | awk 'NR==1 { print substr($0, 10); exit }')
    if [ -z "$main" ]; then
        echo "Not inside a Git repository" >&2
        exit 1
    fi

    sel=$(
        ${git} worktree list \
            | sed "s|^''${main}/||; s|^''${main}[[:space:]]|. |" \
            | column -t \
            | ${peco} --prompt='worktree > '
    ) || exit 1

    [ -z "$sel" ] && exit 0

    rel=''${sel%% *}
    if [ "$rel" = "." ]; then
        path=$main
    else
        path="$main/$rel"
    fi

    if [ ! -d "$path" ]; then
        echo "gw: no such directory: $path" >&2
        exit 1
    fi

    code "$path"
  '';
in
{
  home.packages = [ gb gbd gw ];
}
