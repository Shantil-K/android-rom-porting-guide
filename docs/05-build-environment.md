# 5. Set up the build environment

These steps match the official LineageOS "Build for yourself" guides
(https://wiki.lineageos.org → any device → *Build for yourself*). If they ever disagree
with this file, **the official guide wins**.

## 5.1 Install packages (Ubuntu / Debian / Mint)

Run `scripts/setup-build-env.sh`, or manually:

```bash
sudo apt update
sudo apt install bc bison build-essential ccache curl flex g++-multilib gcc-multilib \
  git git-lfs gnupg gperf imagemagick lib32readline-dev lib32z1-dev libelf-dev \
  liblz4-tool lz4 libsdl1.2-dev libssl-dev libxml2 libxml2-utils lzop pngcrush \
  rsync schedtool squashfs-tools xsltproc zip zlib1g-dev python3 python-is-python3 \
  openjdk-17-jdk-headless adb fastboot heimdall-flash
```

Package names change between distro versions. If one fails, search for it with
`apt search <name>` — don't skip it.

## 5.2 Install `repo`

```bash
mkdir -p ~/bin
curl https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod a+x ~/bin/repo
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc   # or ~/.zshrc
source ~/.bashrc
repo version
```

## 5.3 Configure git

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
git lfs install
```

## 5.4 Enable ccache (makes rebuilds much faster)

```bash
echo 'export USE_CCACHE=1' >> ~/.bashrc
echo 'export CCACHE_EXEC=/usr/bin/ccache' >> ~/.bashrc
source ~/.bashrc
ccache -M 50G
```

## 5.5 Low RAM? Add swap / zram

With 16 GB RAM the build may be killed by the OOM killer (you'll see `Killed` or
`ninja: build stopped: subcommand failed` with no other error).

```bash
sudo fallocate -l 32G /swapfile && sudo chmod 600 /swapfile
sudo mkswap /swapfile && sudo swapon /swapfile
```
