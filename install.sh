#!/bin/zsh -f
# Run a trusted GitHub repository's Setup.command on macOS.
# Usage: ./install.sh owner/repository

# A new Mac may need GitHub CLI just to sign in and fetch the installer.
# Keep this copy in the temporary directory and print its executable path.
download_github_cli() {
  local directory=$1 version=2.88.1
  local arch checksum
  case $(/usr/bin/uname -m) in
    arm64)
      arch=arm64
      checksum=bdbeed4821d450ef0d14821d856c05b308ab449fbf60527f298d96fbf5d2447b
      ;;
    x86_64)
      arch=amd64
      checksum=ff0fc4bdb9699f0c02e5bcdcbd09d0f8e4c4659aa5d30bcd39a3557ed7379b2e
      ;;
    *)
      print -u2 'Unsupported Mac architecture.'
      return 1
      ;;
  esac

  local release="gh_${version}_macOS_$arch"
  local archive="$directory/gh.zip"
  print -u2 'Downloading GitHub CLI for sign-in…'
  /usr/bin/curl -qfsSL --retry 2 --proto '=https' -o "$archive" \
    "https://github.com/cli/cli/releases/download/v$version/$release.zip" || return 1
  if [[ $(/usr/bin/shasum -a 256 "$archive") != "$checksum "* ]]; then
    print -u2 'GitHub CLI download failed verification. Stopping.'
    return 1
  fi
  /usr/bin/ditto -x -k "$archive" "$directory" || return 1
  print -r -- "$directory/$release/bin/gh"
}

sign_in() {
  local cli=$1
  if ! "$cli" auth status --hostname github.com >/dev/null 2>&1; then
    print 'Sign in with the GitHub account invited to this project.'
    "$cli" auth login --hostname github.com --web --git-protocol https
  fi
}

fetch_installer() {
  local cli=$1 repo=$2 installer=$3
  if ! "$cli" api --hostname github.com -H 'Accept: application/vnd.github.raw+json' \
      "repos/$repo/contents/Setup.command" >"$installer"; then
    print -ru2 -- "Could not download Setup.command from $repo. Check your account, invitation and the default branch."
    return 1
  fi
  if [[ ! -s $installer ]] || ! /bin/zsh -fn "$installer"; then
    print -u2 'The project installer is empty or invalid. Stopping.'
    return 1
  fi
}

main() {
  emulate -L zsh
  setopt NO_UNSET PIPE_FAIL
  if [[ $OSTYPE != darwin* || $# != 1 || ! $1 =~ '^[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+$' ]]; then
    print -u2 'Run this in Terminal on a Mac with one GitHub owner/repository.'
    return 1
  fi

  local repo=$1 workdir
  print -r -- "Preparing $repo…"
  workdir=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/mac-setup.XXXXXXXX") || return 1
  {
    local -x PATH="$PATH:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin"
    local cli=${commands[gh]:-}
    if [[ -z $cli ]]; then
      cli=$(download_github_cli "$workdir") || return 1
    fi

    local installer="$workdir/Setup.command"
    sign_in "$cli" || return 1
    fetch_installer "$cli" "$repo" "$installer" || return 1
    /bin/zsh -f "$installer"
  } always {
    /bin/rm -rf -- "$workdir"
  }
}

# Piped scripts read from stdin. Give sign-in and setup the keyboard instead.
main "$@" </dev/tty
