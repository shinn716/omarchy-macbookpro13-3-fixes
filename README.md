# Omarchy fixes for the 2016 15-inch MacBook Pro (MacBookPro13,3)

English | [繁體中文](README.zh-TW.md)

For this model only (T1 Touch Bar). I run it on Omarchy 4.6.3 with kernel 7.3.10-6-omarchy.

| Item | What it fixes |
|---|---|
| Sleep | Hanging after the lid closes, and waking every 40 minutes. Tapping the Touch Bar no longer wakes the Mac, and a USB-C disk in use keeps it awake |
| Hibernation | Touch Bar staying dark after resume |
| Speakers | No sound, silence after sleep, and weak bass ([driver](https://github.com/davidjo/snd_hda_macbookpro), [tuning](https://github.com/dnlbtz/mbp143-audio)) |
| Microphone | Recording that stops after playback ends, and input volume being ignored (80% works well) |
| Touch Bar | Not working after sleep. F1 to F12 show by default |
| Keyboard\* | 中/英 (Caps Lock) switches the input method; Cmd+Z undoes, except in terminals |
| Trackpad\* | Three-finger drag. The old three-finger gestures use four fingers, and one-finger tap-and-drag is off |

\* Added by hand, see [Keyboard and trackpad](#keyboard-and-trackpad).

## Install

1. Install the Touch Bar driver and Wi-Fi calibration file from [sloik/omarchy-macbookpro13-3-t1](https://github.com/sloik/omarchy-macbookpro13-3-t1).
2. Run `./install.sh` as your normal user, then reboot.
3. **Turn the volume down before you play anything for the first time.**

If the Touch Bar and sound are gone after a system update, repeat step 2.

### Keyboard and trackpad

1. Append `hypr/input-additions.lua` to `~/.config/hypr/input.lua`, and remove the existing `caps:escape` line.
2. Cmd+Z: append `hypr/bindings-additions.lua` to `~/.config/hypr/bindings.lua`.
3. Three-finger drag: enable `omarchy_default_gestures = false` in `~/.config/hypr/hyprland.lua`.
4. Run `hyprctl reload`, then check `hyprctl configerrors`.

### Optional: sleep on lid close while plugged in

Skip this if you use an external display with the lid closed. Reboot afterwards.

```bash
sudo install -Dm644 optional/90-lid-suspend.conf /etc/systemd/logind.conf.d/90-lid-suspend.conf
```

### Optional: hibernate on lid close on battery

Sleep empties a full battery in under 12 hours. Hibernation turns the Mac off, but waking takes a full boot. Run `./install.sh` first; the setup creates a swap file the size of your memory.

```bash
omarchy-hibernation-setup
# after the reboot, test `systemctl hibernate` once, then:
sudo install -Dm644 optional/91-lid-hibernate.conf /etc/systemd/logind.conf.d/91-lid-hibernate.conf
sudo systemctl reload systemd-logind
# hibernate at 10% battery, instead of sleeping at 2%
sudo install -Dm644 optional/90-hibernate.conf /etc/UPower/UPower.conf.d/90-hibernate.conf
sudo systemctl restart upower
```

If you close the lid while plugged in and unplug later, the battery may keep draining (not tested).

## Known limits

- Deep (S3) sleep does not work: the Mac wakes by itself and loses its USB-C ports until a reboot.
- Recording with a headset microphone probably still stops when playback ends.
- Not tested: `install.sh` on a fresh system, switching to headphones and their sound after sleep, high volume, overnight or automatic hibernation, and sleep with a real USB-C disk.

## Uninstall

Pause playback and turn the volume down first: without the tuning, the speakers have no crossover or overheating protection.

```bash
# Speaker tuning
rm ~/.config/wireplumber/wireplumber.conf.d/90-mbp143-audio.conf
rm ~/.config/pipewire/pipewire.conf.d/90-mbp143-audio.conf
rm ~/.local/share/wireplumber/scripts/device/mbp143-audio-device.lua
rm -r ~/.local/share/mbp143-audio ~/.lv2/mbp143-audio.lv2

# Speaker driver
sudo dkms remove snd_hda_macbookpro/0.1 --all
sudo rm -r /usr/src/snd_hda_macbookpro-0.1

# System settings (run in this folder)
(cd system && find . -type f -printf '/%P\n') | xargs sudo rm
sudo rm -f /etc/systemd/logind.conf.d/90-lid-suspend.conf /etc/systemd/logind.conf.d/91-lid-hibernate.conf /etc/UPower/UPower.conf.d/90-hibernate.conf
```

Reboot when done. To remove hibernation too, run `omarchy-hibernation-remove`.

## License

MIT, except for these files, which keep their upstream license:

- `system/usr/lib/systemd/system-sleep/90-mbp-sleep`: GPL-2.0, based on [mihneadevries/mbp14-3-linux-sleep-fix](https://github.com/mihneadevries/mbp14-3-linux-sleep-fix)
- `patches/snd_hda_macbookpro.patch`: GPL-2.0, as snd_hda_macbookpro
- `patches/apple-ib-drv.patch`: GPL-2.0, as the [t1-touchbar](https://github.com/AJ-dev-i60/t1-touchbar) driver; the fix follows [creolben/macbook-t1-touchbar#1](https://github.com/creolben/macbook-t1-touchbar/pull/1)
- `patches/mbp143-audio.patch`: MIT, Copyright (c) 2026 Daniel Betz
