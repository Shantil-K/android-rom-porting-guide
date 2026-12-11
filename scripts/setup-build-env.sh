#!/usr/bin/env bash
# Installs packages needed to build LineageOS/AOSP on Ubuntu, Debian or Linux Mint,
# installs the `repo` tool, and configures ccache.
# Read it before running it: it uses sudo.
set -euo pipefail

if ! command -v apt >/dev/null; then
  echo "This script supports apt-based distros only. Install the equivalents of the"
  echo "packages listed below with your package manager." >&2
  exit 1
fi

PKGS=(
  bc bison build-essential ccache curl flex g++-multilib gcc-multilib git git-lfs
  gnupg gperf imagemagick lib32readline-dev lib32z1-dev libelf-dev lz4 libsdl1.2-dev
  libssl-dev libxml2 libxml2-utils lzop pngcrush rsync schedtool squashfs-tools
  xsltproc zip unzip zlib1g-dev python3 python-is-python3 openjdk-17-jdk-headless
  adb fastboot heimdall-flash android-sdk-libsparse-utils
)

sudo apt update
for p in "${PKGS[@]}"; do
  if ! sudo apt install -y "$p"; then
    echo "WARNING: could not install '$p' — search for its new name with: apt search $p" >&2
  fi
done

mkdir -p "$HOME/bin"
if [ ! -x "$HOME/bin/repo" ]; then
  curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o "$HOME/bin/repo"
  chmod a+x "$HOME/bin/repo"
fi

git lfs install
ccache -M 50G || true

cat <<'EOF'

Done. Add these to your ~/.bashrc or ~/.zshrc if they are not there yet:

  export PATH="$HOME/bin:$PATH"
  export USE_CCACHE=1
  export CCACHE_EXEC=/usr/bin/ccache

Then also set your git identity:
  git config --global user.name  "Your Name"
  git config --global user.email "you@example.com"
EOF
