#!/usr/bin/env bash
# Read-only preview of what bootstrap.sh would change. Modifies nothing.
# Usage: ./dryrun.sh            (target = $HOME)
#        TARGET=/some/dir ./dryrun.sh   (preview against another directory)
set -uo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${TARGET:-$HOME}"
# package list is read from bootstrap.sh so the two can never drift
read -r -a PACKAGES <<<"$(sed -nE 's/^stow .* -t "\$HOME" (.*)$/\1/p' "$DOTFILES/bootstrap.sh")"
((${#PACKAGES[@]})) || { echo "ERROR: cannot read package list from bootstrap.sh"; exit 1; }
BREWFILE="$DOTFILES/Brewfile"
stow_failed=0; pkg_missing=0

[[ -t 1 ]] && { B=$'\e[1m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; D=$'\e[2m'; Z=$'\e[0m'; } || B= G= Y= R= D= Z=
hdr() { printf '\n%s== %s ==%s\n' "$B" "$*" "$Z"; }
add_n=0; same_n=0; confl_n=0; diff_n=0; mkdir_n=0
confl_list=(); add_list=()

# ---------------------------------------------------------------- stage 0
hdr "Stage 0: environment"
echo "repo:   $DOTFILES"
echo "target: $TARGET"
echo "arch:   $(uname -m)  os: $(uname -s)"
[[ "$(uname -s)" == Darwin ]] || echo "${Y}WARN${Z} not macOS; bootstrap.sh assumes macOS/Apple Silicon"
[[ -f "$BREWFILE" ]] || { echo "${R}ERROR${Z} Brewfile missing"; exit 1; }
HAVE_BREW=0; BREW=""
if command -v brew >/dev/null 2>&1; then BREW=brew
elif [[ -x /opt/homebrew/bin/brew ]]; then BREW=/opt/homebrew/bin/brew; fi
[[ -n "$BREW" ]] && HAVE_BREW=1
HAVE_STOW=0; command -v stow >/dev/null 2>&1 && HAVE_STOW=1
echo "brew:   $([[ $HAVE_BREW == 1 ]] && echo "present ($BREW)" || echo "${Y}MISSING${Z} -> bootstrap.sh would download and run the Homebrew installer")"
echo "stow:   $([[ $HAVE_STOW == 1 ]] && echo present || echo "${Y}MISSING${Z} -> installed by 'brew bundle' (it is in the Brewfile)")"

# ---------------------------------------------------------------- stage 1
hdr "Stage 1: Homebrew install"
if [[ $HAVE_BREW == 0 ]]; then
  echo "Would install Homebrew to /opt/homebrew (needs sudo, Xcode CLT)."
fi

# ---------------------------------------------------------------- stage 2
hdr "Stage 2: brew bundle (Brewfile)"
count() { grep -c "^$1 " "$BREWFILE" || true; }
echo "Brewfile entries: taps=$(count tap) brew=$(count brew) cask=$(count cask) mas=$(count mas) vscode=$(count vscode) uv=$(count uv) npm=$(count npm) other=$(grep -vcE '^(tap|brew|cask|mas|vscode|uv|npm|#|$)' "$BREWFILE" || true)"
if [[ $HAVE_BREW == 0 ]]; then
  echo "Everything in the Brewfile would be installed (brew not present)."
else
  inst_taps=$($BREW tap 2>/dev/null)
  inst_formula=$($BREW list --formula -1 2>/dev/null)
  inst_cask=$($BREW list --cask -1 2>/dev/null)
  report_missing() { # $1=label $2=installed-list $3=Brewfile-kind
    local kind="$3" miss=() name base
    while IFS= read -r name; do
      [[ -z "$name" ]] && continue
      base="${name##*/}"
      grep -qxF -e "$name" -e "$base" <<<"$2" || miss+=("$name")
    done < <(sed -nE "s/^$kind \"([^\"]+)\".*/\1/p" "$BREWFILE")
    if ((${#miss[@]})); then
      echo "${Y}$1 to install (${#miss[@]}):${Z}"; printf '  + %s\n' "${miss[@]}"
    else
      echo "${G}$1: all present${Z}"
    fi
  }
  report_missing "taps"     "$inst_taps"    tap
  report_missing "formulae" "$inst_formula" brew
  report_missing "casks"    "$inst_cask"    cask
  echo
  echo "${D}brew's own verdict (also covers uv/npm/vscode/mas, flags outdated):${Z}"
  HOMEBREW_NO_AUTO_UPDATE=1 $BREW bundle check --verbose --file="$BREWFILE" 2>&1 | sed 's/^/  /'
fi
echo "${D}Note: apps from casks are written to /Applications; formulae to $($BREW --prefix 2>/dev/null || echo /opt/homebrew).${Z}"

# ---------------------------------------------------------------- stage 3
hdr "Stage 3: stow symlinks into $TARGET"
[[ -d "$TARGET/.config" ]] && echo ".config: exists" || { echo ".config: ${Y}would be created${Z} (mkdir -p)"; ((mkdir_n++)); }

declare -A seen_dir
for pkg in "${PACKAGES[@]}"; do
  pdir="$DOTFILES/$pkg"
  [[ -d "$pdir" ]] || { echo; echo "${R}ERROR${Z} package dir missing: $pkg (listed in bootstrap.sh)"; pkg_missing=1; continue; }
  echo
  echo "${B}[$pkg]${Z}"
  while IFS= read -r f; do
    rel="${f#"$pdir"/}"
    tgt="$TARGET/$rel"
    # parent dirs that don't exist yet
    d="$(dirname "$rel")"
    while [[ "$d" != "." && -z "${seen_dir[$d]:-}" ]]; do
      seen_dir[$d]=1
      if [[ ! -e "$TARGET/$d" && ! -L "$TARGET/$d" ]]; then
        echo "  ${Y}MKDIR${Z}    ~/$d"; ((mkdir_n++))
      fi
      d="$(dirname "$d")"
    done
    if [[ -L "$tgt" ]]; then
      cur="$(cd "$(dirname "$tgt")" 2>/dev/null && realpath "$tgt" 2>/dev/null)"
      if [[ "$cur" == "$(realpath "$f")" ]]; then
        echo "  ${G}OK${Z}       ~/$rel (already linked to repo)"; ((same_n++))
      else
        echo "  ${R}CONFLICT${Z} ~/$rel is a symlink to $(readlink "$tgt") (stow would abort)"
        confl_list+=("~/$rel"); ((confl_n++))
      fi
    elif [[ -e "$tgt" ]]; then
      if cmp -s "$f" "$tgt"; then
        echo "  ${R}CONFLICT${Z} ~/$rel exists, content identical to repo (stow still aborts; safe to remove then re-run)"
      else
        echo "  ${R}CONFLICT${Z} ~/$rel exists and DIFFERS from repo (stow would abort; back it up)"
        ((diff_n++))
      fi
      confl_list+=("~/$rel"); ((confl_n++))
    else
      echo "  ${G}ADD${Z}      ~/$rel -> repo/$pkg/$rel"
      add_list+=("~/$rel"); ((add_n++))
    fi
  done < <(find "$pdir" -type f ! -name .DS_Store | sort)
done

# authoritative cross-check with stow itself (if available)
echo
if [[ $HAVE_STOW == 1 ]]; then
  echo "${B}stow's own dry run (authoritative):${Z}"
  mkdir -p "$TARGET" 2>/dev/null
  stow_out="$(cd "$DOTFILES" && stow -n -v --no-folding -t "$TARGET" "${PACKAGES[@]}" 2>&1)"; stow_rc=$?
  grep -E 'WARNING|ERROR|CONFLICT|cannot|existing target' <<<"$stow_out" | sed 's/^/  /' || true
  if [[ $stow_rc -eq 0 ]]; then echo "  ${G}stow exit 0: would succeed${Z}"
  else echo "  ${R}stow exit $stow_rc: bootstrap.sh would FAIL at this stage${Z}"; stow_failed=1; fi
else
  echo "${D}stow not installed yet; skipped authoritative check (re-run after 'brew bundle').${Z}"
fi

# ---------------------------------------------------------------- summary
hdr "Summary"
echo "symlinks to ADD:        $add_n"
echo "already correct:        $same_n"
echo "CONFLICTS:              $confl_n  (of which differing content: $diff_n)"
echo "directories to create:  $mkdir_n"
echo "files never modified:   bootstrap.sh does not edit or delete any existing file"
((pkg_missing)) && stow_failed=1
if ((stow_failed)); then
  echo "${R}bootstrap.sh would fail at the stow stage (see errors above).${Z}"; exit 1
fi
if ((confl_n)); then
  echo
  echo "${R}Resolve before running bootstrap.sh (move aside, e.g. mv ~/.zshrc ~/.zshrc.bak):${Z}"
  printf '  %s\n' "${confl_list[@]}"
  exit 1
fi
echo "${G}No conflicts: bootstrap.sh should apply cleanly.${Z}"
echo "${D}Not covered: secrets listed in README (~/.ssh, ~/env, ...) must be restored manually.${Z}"
