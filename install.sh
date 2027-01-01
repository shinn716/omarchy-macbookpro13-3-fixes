#!/bin/bash
# Installs the MacBookPro13,3 fixes in this repository. Run as your normal user, then reboot.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
repo=$PWD

# say <Chinese> <English>
say() { if [[ ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} == zh* ]]; then echo "$1"; else echo "$2"; fi; }

[[ $EUID -ne 0 ]] || { say "請用一般使用者執行，需要時會自動呼叫 sudo。" "Run this as your normal user; it calls sudo when needed." >&2; exit 1; }
model=$(cat /sys/class/dmi/id/product_name)
[[ $model == MacBookPro13,3 ]] || { say "這些修正只適用 MacBookPro13,3，這台是 $model。" "These fixes are for the MacBookPro13,3 only; this is a $model." >&2; exit 1; }

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

# built <module/version>: installed for the running kernel?
built() { [[ $(dkms status "$1" -k "$(uname -r)") == *installed* ]]; }

# fetch <url> <commit> <dir> <patch>
fetch() {
  git clone -q "$1" "$work/$3"
  git -C "$work/$3" checkout -q "$2"
  git -C "$work/$3" apply "$repo/patches/$4"
}

say "==> 套件" "==> Packages"
headers=$(pacman -Qqo "/usr/lib/modules/$(uname -r)/vmlinuz")-headers
packages=(base-devel git wget dkms "$headers")
# rustup provides cargo too, and conflicts with the rust package
command -v cargo >/dev/null || packages+=(rust)
omarchy pkg add "${packages[@]}"
# If dkms first came in as a dependency, Omarchy's orphan cleanup removes it, and the next kernel gets no drivers.
sudo pacman -D --asexplicit dkms "$headers"

say "==> 睡眠、Touch Bar 與音效省電設定" "==> Sleep, Touch Bar and audio power settings"
while read -r f; do
  sudo install -Dm"$(stat -c %a "system/$f")" "system/$f" "/$f"
done < <(cd system && find . -type f -printf '%P\n')

say "==> 喇叭驅動" "==> Speaker driver"
commit=1931615d723899f64b352e9e7ed2368c21c49728
src=/usr/src/snd_hda_macbookpro-0.1
# The version is always 0.1, so remember which source was built.
stamp="$commit $(sha256sum < patches/snd_hda_macbookpro.patch)"
if [[ $(cat "$src/.source" 2>/dev/null) != "$stamp" ]]; then
  fetch https://github.com/davidjo/snd_hda_macbookpro "$commit" driver snd_hda_macbookpro.patch
  rm -rf "$work/driver/.git"
  echo "$stamp" > "$work/driver/.source"
  if [[ -n $(dkms status snd_hda_macbookpro/0.1) ]]; then
    sudo dkms remove snd_hda_macbookpro/0.1 --all
  fi
  sudo rm -rf "$src"
  sudo cp -rT "$work/driver" "$src"
fi
if built snd_hda_macbookpro/0.1; then
  say "已是最新，略過" "Already up to date, skipping"
else
  sudo dkms install snd_hda_macbookpro/0.1 -k "$(uname -r)"
fi

say "==> Touch Bar 睡眠後恢復" "==> Touch Bar after sleep"
tb=/usr/src/apple-ib-drv-0.1
if [[ ! -f $tb/apple-touchbar.c ]]; then
  say "找不到 Touch Bar 驅動，請照 README 先安裝，再重跑一次" "Touch Bar driver not found; install it as the README says, then run this again"
elif grep -q 'return rc < 0 ? rc : 0;' "$tb/apple-touchbar.c" && built apple-ib-drv/0.1; then
  say "已是最新，略過" "Already up to date, skipping"
else
  if grep -q 'return rc < 0 ? rc : 0;' "$tb/apple-touchbar.c"; then
    : # already patched, only missing for this kernel
  elif grep -q appletb_resume "$tb/apple-touchbar.c"; then
    # patched by the first release, which lacks only the key fix
    sudo sed -i '/^static int appletb_set_tb_mode/,/^}/ s|^\treturn rc;$|\t/* success is the number of bytes sent, but the worker expects 0 */\n\treturn rc < 0 ? rc : 0;|' "$tb/apple-touchbar.c"
  else
    sudo patch -p1 -d "$tb" < patches/apple-ib-drv.patch
  fi
  sudo dkms build apple-ib-drv/0.1 -k "$(uname -r)" --force
  sudo dkms install apple-ib-drv/0.1 -k "$(uname -r)" --force
fi

say "==> Apple 喇叭調校（只裝在家目錄）" "==> Apple speaker tuning (home folder only)"
fetch https://github.com/dnlbtz/mbp143-audio d18149e dsp mbp143-audio.patch
make -C "$work/dsp" CARGOFLAGS=--locked
cd "$work/dsp"
data=$HOME/.local/share
install -Dm755 target/release/libmbp143audio.so "$HOME/.lv2/mbp143-audio.lv2/mbp143-audio.so"
install -m644 lv2/*.ttl "$HOME/.lv2/mbp143-audio.lv2/"
install -Dm644 -t "$data/mbp143-audio" graphs/speakers.json LICENSE
install -Dm644 -t "$data/wireplumber/scripts/device" conf/mbp143-audio-device.lua
# Programs get no access until WirePlumber has hidden the unprotected raw speaker output.
install -Dm644 conf/pipewire.conf "$HOME/.config/pipewire/pipewire.conf.d/90-mbp143-audio.conf"
mkdir -p "$HOME/.config/wireplumber/wireplumber.conf.d"
sed "s|@DATADIR@|$data|g" conf/wireplumber.conf.in > "$HOME/.config/wireplumber/wireplumber.conf.d/90-mbp143-audio.conf"

say "完成。請重新開機，並先把音量調低再播放。" "Done. Reboot, and turn the volume down before playing anything."
