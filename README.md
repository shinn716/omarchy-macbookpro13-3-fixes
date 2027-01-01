# Omarchy fixes for the 2016 15-inch MacBook Pro (MacBookPro13,3)

English | [繁體中文](README.zh-TW.md)

I run these on Omarchy 4.6.3 with kernel 7.3.10-6-omarchy. They are specific to this model, which has the T1 Touch Bar, so don't apply them to another Mac unchanged.

| Item | Problem | Fix |
|---|---|---|
| Sleep | Hangs after closing the lid | Thunderbolt and Wi-Fi are detached before sleep and come back on wake, using s2idle. External USB-C disks are unmounted first. If one is still in use, the Mac stays awake |
| Sleep | The T1 chip wakes the Mac every 40 minutes | The sleep script turns off its wake-up; tapping the Touch Bar no longer wakes the Mac |
| Hibernation | The Touch Bar stays dark after resume | Hibernation uses `shutdown` mode instead of `platform`. USB-C disks are unmounted first, as for sleep |
| Speaker driver | No sound at all | [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro) with PRs #238 and #249, and audio power saving turned off |
| Speaker driver | Silent after sleep if a program was still holding the speakers, even a paused player | Driver patch that sets the speakers up again on every wake |
| Microphone | Recording stops without an error a few seconds after playback ends, and the input volume setting is ignored | Speaker driver patch. 80% input volume suits normal speech here |
| Speaker sound | Thin, weak bass | Apple's speaker parameters (layout 57), from [mbp143-audio](https://github.com/dnlbtz/mbp143-audio) |
| Touch Bar | Shows media keys by default | Shows F1 to F12 by default |
| Touch Bar | Stays dark, or lights up but ignores taps, after sleep | Driver patch that restores the display and the keys on wake |
| 中/英 key (Caps Lock) | Does nothing | Switches the input method (added by hand, see below) |
| Cmd+Z | Does nothing | Undoes, except in terminals, where Ctrl+Z suspends the running program (added by hand, see below) |
| Trackpad | No macOS-style three-finger drag; tapping and then resting one finger holds the button down | Three-finger drag works, one-finger tap-and-drag is off, and the old three-finger gestures move to four fingers (added by hand, see below) |

## Install

1. Install the Touch Bar driver and Wi-Fi calibration file first. Both come from
   [sloik/omarchy-macbookpro13-3-t1](https://github.com/sloik/omarchy-macbookpro13-3-t1)
   (I compared against `50b45d5`), so follow the instructions there. The Wi-Fi file holds your computer's MAC address, which is why it isn't in this repository.
2. Run this as your normal user, then reboot:

   ```bash
   ./install.sh
   ```

3. **Turn the volume down before you play anything for the first time.**

If the Touch Bar and the sound are both gone after a system update, the drivers were not built for the new kernel. Run `./install.sh` again, then reboot.
This happened to me because Omarchy's cleanup of unused packages had removed `dkms`; `install.sh` now marks it as wanted.

### Keyboard and trackpad

Add the contents of `hypr/input-additions.lua` to the end of `~/.config/hypr/input.lua`, and remove the existing `caps:escape` line.
For Cmd+Z, add the contents of `hypr/bindings-additions.lua` to the end of `~/.config/hypr/bindings.lua`.
Three-finger drag also needs `omarchy_default_gestures = false` enabled in `~/.config/hypr/hyprland.lua`.
Check the result with `hyprctl reload` and `hyprctl configerrors`.

### Optional: sleep on lid close while plugged in

Omarchy stays awake when you close the lid on external power, because the Mac could otherwise fall asleep while you use an external display.
If you never work that way, you can make it sleep instead. Run this, then reboot:

```bash
sudo install -Dm644 optional/90-lid-suspend.conf /etc/systemd/logind.conf.d/90-lid-suspend.conf
```

### Optional: hibernate on lid close on battery

Sleep still uses a lot of power on this Mac: a full battery was empty in under 12 hours, about 4 W. Hibernation saves memory to the SSD and turns the Mac off.
Waking takes a normal boot, including the disk password.

Run `./install.sh` first. Then set up hibernation, which creates a swap file the size of your memory, and reboot:

```bash
omarchy-hibernation-setup
# after the reboot, test `systemctl hibernate` once, then:
sudo install -Dm644 optional/91-lid-hibernate.conf /etc/systemd/logind.conf.d/91-lid-hibernate.conf
sudo systemctl reload systemd-logind
# hibernate at 10% battery, instead of sleeping at 2%
sudo install -Dm644 optional/90-hibernate.conf /etc/UPower/UPower.conf.d/90-hibernate.conf
sudo systemctl restart upower
```

On external power the lid setting does not change. If you close the lid while plugged in and unplug later, the Mac may stay in normal sleep and keep draining the battery (not tested).

## Why the speaker parameters fit

The `layout-id` in this Mac's firmware is `39 00 00 00`, or 57. The MacBookPro14,3, which mbp143-audio was written for, uses the same number.
To check your own machine, add `dump_apple_properties` to the kernel command line for one boot, then run:

```bash
journalctl -k -b | grep -A1 'property: layout-id'
```

`patches/mbp143-audio.patch` takes out the microphone processing, which can mute the internal microphone
([upstream issue #1](https://github.com/dnlbtz/mbp143-audio/issues/1)).

## Not tested yet

- A full run of `install.sh` on a fresh system (I installed the parts one by one, on one machine)
- Automatic switching when headphones are plugged in or out, and high volume
- Headset microphones. From the driver code, recording with one probably still stops when playback ends
- Hibernating overnight, unplugging after closing the lid, and the automatic hibernation at 10% battery. In `shutdown` mode hibernation has worked twice: once plugged in with `systemctl hibernate`, and once on battery by closing the lid
- Whether plugged-in headphones still have sound after sleep
- Sleep with a real USB-C disk attached. On simulated disks, unmounting works, encrypted disks get locked, and a disk in use blocks sleep

## Does not work

- Sleep in deep (S3) mode: the Mac wakes by itself after about 4 seconds, and the USB-C ports are gone until a reboot

## Uninstall

Pause all playback and turn the volume down first. Without the tuning, the speakers have no crossover or overheating protection.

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
