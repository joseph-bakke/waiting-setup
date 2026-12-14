#!/bin/zsh -f
# Run ./install.sh owner/repository on a Mac.
# Only use a repository you trust. Its Setup.command runs as your user.

main() {
  local repo=${1:-}
  local repo_pattern='^[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+$'
  if [[ $OSTYPE != darwin* || $# != 1 || ! $repo =~ $repo_pattern ]]; then
    print -u2 'Run this in Terminal on a Mac with one GitHub owner/repository.'
    return 1
  fi

  print "Preparing $repo…"
  local workdir gh
  workdir=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/mac-setup.XXXXXXXX") || return 1
  local installer="$workdir/Setup.command"

  {
    gh=$(github_cli_path "$workdir") || return 1
    sign_in "$gh" || return 1
    download_installer "$gh" "$repo" "$installer" || return 1
    /bin/zsh -f "$installer"
  } always {
    /bin/rm -rf -- "$workdir"
  }
}

# Use the existing GitHub CLI, or download a temporary copy for this run.
github_cli_path() {
  local directory=$1
  local PATH="$PATH:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin"
  command -v gh || download_github_cli "$directory"
}

sign_in() {
  local gh=$1
  if "$gh" auth status --hostname github.com >/dev/null 2>&1; then
    return 0
  fi

  print 'Sign in with the GitHub account invited to this project.'
  "$gh" auth login --hostname github.com --web --git-protocol https
}

download_installer() {
  local gh=$1 repo=$2 installer=$3
  local endpoint="repos/$repo/contents/Setup.command"

  if ! "$gh" api --hostname github.com \
      -H 'Accept: application/vnd.github.raw+json' "$endpoint" >"$installer"; then
    print -u2 "Could not download Setup.command from $repo."
    print -u2 'Check your account, invitation and the default branch.'
    return 1
  fi

  # Parse the whole script before running any of it.
  if [[ ! -s $installer ]] || ! /bin/zsh -fn "$installer"; then
    print -u2 'The project installer is empty or invalid. Stopping.'
    return 1
  fi
}

# Keep stdout for the executable path. Progress goes to the terminal on stderr.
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
  local url="https://github.com/cli/cli/releases/download/v$version/$release.zip"
  local archive="$directory/gh.zip"

  print -u2 'Downloading GitHub CLI for sign-in…'
  /usr/bin/curl -qfsSL --retry 2 --proto '=https' -o "$archive" "$url" || return 1

  local digest
  digest=$(/usr/bin/shasum -a 256 "$archive") || return 1
  if [[ ${digest%% *} != "$checksum" ]]; then
    print -u2 'GitHub CLI download failed verification. Stopping.'
    return 1
  fi

  /usr/bin/ditto -x -k "$archive" "$directory" || return 1
  print -r -- "$directory/$release/bin/gh"
}

# Piped scripts read from stdin. Give sign-in and setup the keyboard instead.
main "$@" </dev/tty
