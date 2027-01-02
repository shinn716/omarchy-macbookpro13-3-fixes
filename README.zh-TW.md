# 2016 年 15 吋 MacBook Pro（MacBookPro13,3）的 Omarchy 修正

[English](README.md) | 繁體中文

只適用這個機型（有 T1 Touch Bar）。我用的是 Omarchy 4.6.3、核心 7.3.10-6-omarchy。

| 項目 | 修正了什麼 |
|---|---|
| 睡眠 | 闔上螢幕後當機、每 40 分鐘自己醒來。改完後點 Touch Bar 叫不醒電腦，USB-C 硬碟還在用時也不會睡 |
| 休眠 | 醒來後 Touch Bar 不亮 |
| 喇叭 | 沒聲音、睡醒後沒聲音、低音不夠（[驅動](https://github.com/davidjo/snd_hda_macbookpro)、[調校](https://github.com/dnlbtz/mbp143-audio)） |
| 麥克風 | 停止播放後錄音會斷、輸入音量調了沒用（設 80% 剛好） |
| Touch Bar | 睡醒後不能用。預設改成顯示 F1 到 F12 |
| 鍵盤\* | 中/英 鍵切換輸入法；Cmd+Z 復原，終端機除外 |
| 觸控板\* | 三指拖曳。原本的三指手勢改成四指，單指輕點後拖曳已關掉 |

\* 要手動加入，見[鍵盤與觸控板](#鍵盤與觸控板)。

## 安裝

1. 先從 [sloik/omarchy-macbookpro13-3-t1](https://github.com/sloik/omarchy-macbookpro13-3-t1) 裝 Touch Bar 驅動和 Wi-Fi 校正檔。
2. 用一般使用者執行 `./install.sh`，再重新開機。
3. **第一次播放前先把音量調低。**

系統更新後 Touch Bar 和聲音都不見的話，重做第 2 步。

### 鍵盤與觸控板

1. 把 `hypr/input-additions.lua` 的內容加到 `~/.config/hypr/input.lua` 最後，再刪掉原本的 `caps:escape` 那一行。
2. Cmd+Z：把 `hypr/bindings-additions.lua` 的內容加到 `~/.config/hypr/bindings.lua` 最後。
3. 三指拖曳：在 `~/.config/hypr/hyprland.lua` 啟用 `omarchy_default_gestures = false`。
4. 執行 `hyprctl reload`，再用 `hyprctl configerrors` 檢查。

### 選用：接電源時闔上螢幕也睡眠

會闔著筆電用外接螢幕的人請跳過。跑完要重新開機。

```bash
sudo install -Dm644 optional/90-lid-suspend.conf /etc/systemd/logind.conf.d/90-lid-suspend.conf
```

### 選用：用電池時闔上螢幕就休眠

睡眠時，充飽的電池撐不到 12 小時。休眠會直接關機，但醒來得重新開機一次。先跑過 `./install.sh`；設定時會建立跟記憶體一樣大的 swap 檔。

```bash
omarchy-hibernation-setup
# 重新開機後，先用 systemctl hibernate 測一次，再執行：
sudo install -Dm644 optional/91-lid-hibernate.conf /etc/systemd/logind.conf.d/91-lid-hibernate.conf
sudo systemctl reload systemd-logind
# 電量剩 10% 就休眠，而不是等到 2% 才睡眠
sudo install -Dm644 optional/90-hibernate.conf /etc/UPower/UPower.conf.d/90-hibernate.conf
sudo systemctl restart upower
```

插著電闔上螢幕、之後才拔電源的話，可能會繼續耗電（還沒測過）。

## 已知限制

- deep（S3）睡眠不能用：電腦會自己醒來，USB-C 孔也要重新開機才會恢復。
- 用耳機麥克風錄音時，一停止播放很可能還是會斷。
- 還沒測過：在全新系統上跑 `install.sh`、切換到耳機和睡醒後的耳機聲音、高音量、休眠一整晚或低電量自動休眠、接著真正的 USB-C 硬碟睡眠。

## 移除

先暫停播放，並把音量調低：調校一拿掉，喇叭就沒有分頻和過熱保護了。

```bash
# 喇叭調校
rm ~/.config/wireplumber/wireplumber.conf.d/90-mbp143-audio.conf
rm ~/.config/pipewire/pipewire.conf.d/90-mbp143-audio.conf
rm ~/.local/share/wireplumber/scripts/device/mbp143-audio-device.lua
rm -r ~/.local/share/mbp143-audio ~/.lv2/mbp143-audio.lv2

# 喇叭驅動
sudo dkms remove snd_hda_macbookpro/0.1 --all
sudo rm -r /usr/src/snd_hda_macbookpro-0.1

# 系統設定（在這個資料夾執行）
(cd system && find . -type f -printf '/%P\n') | xargs sudo rm
sudo rm -f /etc/systemd/logind.conf.d/90-lid-suspend.conf /etc/systemd/logind.conf.d/91-lid-hibernate.conf /etc/UPower/UPower.conf.d/90-hibernate.conf
```

弄完重新開機。休眠也要移除的話，執行 `omarchy-hibernation-remove`。

## 授權

MIT，但以下檔案沿用上游的授權：

- `system/usr/lib/systemd/system-sleep/90-mbp-sleep`：GPL-2.0，改自 [mihneadevries/mbp14-3-linux-sleep-fix](https://github.com/mihneadevries/mbp14-3-linux-sleep-fix)
- `patches/snd_hda_macbookpro.patch`：沿用 snd_hda_macbookpro 的 GPL-2.0
- `patches/apple-ib-drv.patch`：沿用 [t1-touchbar](https://github.com/AJ-dev-i60/t1-touchbar) 驅動的 GPL-2.0，修法參考 [creolben/macbook-t1-touchbar#1](https://github.com/creolben/macbook-t1-touchbar/pull/1)
- `patches/mbp143-audio.patch`：MIT，Copyright (c) 2026 Daniel Betz
