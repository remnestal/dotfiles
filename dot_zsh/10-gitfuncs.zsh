# Git functions

# Git status
gs() {
  git status
}

# Git commit. Signing is handled by commit.gpgsign in ~/.gitconfig.
gc() {
  git commit "$@"
}

# Git pull
gp() {
  git pull "$@"
}

# Git log with custom formatting, post-processed per commit line:
#   \x01<parents>\x01<hash>\x02<date>\x03<%G?><subject and the rest>
# Two parents mean a merge, grayed after the hash. The %G? letter becomes a
# mark: ✔ trusted, ? unverifiable, ✘ unsigned, ! bad/expired/revoked.
# Colour only on a terminal.
gl() {
  local color=never
  local -a pager=(cat)
  if [[ -t 1 ]]; then
    color=always
    pager=(less -FRX)
  fi
  local filter='
    my %glyph = (G => "✔", U => "?", E => "?", N => "✘");
    my %code  = (G => "32", U => "38;5;242", E => "38;5;242", N => "31");
    s{\x01([^\x01]*)\x01([^\x02]*)\x02([^\x03]*)\x03(.)(.*)}{
      my ($p, $h, $d, $s, $r) = ($1, $2, $3, $4, $5);
      my $g = $glyph{$s} // "!";
      if ($ENV{GL_COLOR}) {
        if ($p =~ / /) { $r =~ s/\e\[[0-9;]*m//g; $r = "\e[38;5;242m$r\e[0m" }
        $g = "\e[" . ($code{$s} // "1;31") . "m$g\e[0m";
      }
      "$h$d$g$r"
    }e;
  '
  git log --graph --date=short --color=$color \
    --decorate-refs-exclude=refs/remotes/origin/HEAD \
    --pretty=format:'%x01%p%x01%C(yellow)%h%C(reset)%x02 %C(242)%ad%C(reset) %x03%G? %s%C(auto)%d%C(reset) %C(242)· %an%C(reset)' "$@" |
    GL_COLOR=${${(M)color:#always}:+1} perl -pe "$filter" |
    "${pager[@]}"
}

# Git diff. Without a revision, shows the current branch's whole change:
# everything since it left the default branch, committed or not. Flags such as
# --stat, and paths after --, keep that default. --staged shows what the next
# commit holds, as `git diff --staged` does. Any other argument goes to git diff
# as it is, so `gd A B` works as usual. -y or --side shows it side by side
# through delta.
gd() {
  local side=0 branch=1 arg
  local -a args
  for arg in "$@"; do
    case $arg in
      -y|--side) side=1 ;;
      *) args+=("$arg") ;;
    esac
  done

  # A revision is any non-flag argument before --. --staged and --cached
  # compare with HEAD, so they turn the default off too.
  for arg in "${args[@]}"; do
    [[ $arg == -- ]] && break
    [[ $arg == --staged || $arg == --cached ]] && { branch=0; break; }
    [[ $arg == -* ]] || { branch=0; break; }
  done

  if (( branch )); then
    local default base
    default=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null) || default=main
    base=$(git merge-base "$default" HEAD 2>/dev/null) && args=("$base" "${args[@]}")
  fi

  # Git pages with LESS=FRX, and the X leaves the diff on screen after quitting.
  # Without it, less uses the alternate screen; a diff that fits still prints.
  if (( side )); then
    if ! command -v delta >/dev/null; then
      echo "gd: --side needs delta (brew install git-delta)" >&2
      return 1
    fi
    # Delta wraps a long line twice by default, then truncates it.
    LESS=FR git -c core.pager='delta --side-by-side --wrap-max-lines=unlimited' diff "${args[@]}"
  else
    LESS=FR git diff "${args[@]}"
  fi
}

# Git add
ga() {
  git add "${@:-.}"
  git status
}

# Git add changes with patch, plus new and removed files
gap() {
  # Run interactive patch add for tracked files
  git add -p "$@"

  # Handle untracked files
  for file in $(git ls-files --others --exclude-standard -- "$@"); do
    while true; do
      printf "Add '%s'? [y/n] " "$file"
      read -r reply </dev/tty
      case "$reply" in
        y|Y)
          git add "$file"
          break
          ;;
        n|N)
          break
          ;;
        *)
          echo "Please answer y or n."
          ;;
      esac
    done
  done
  git status
}
