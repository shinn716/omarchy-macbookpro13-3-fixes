# 2016 年 15 吋 MacBook Pro（MacBookPro13,3）的 Omarchy 修正

[English](README.md) | 繁體中文

我在 Omarchy 4.6.3、核心 7.3.10-6-omarchy 上使用。內容是針對這個機型（配備 T1 Touch Bar）做的，其他 Mac 請不要直接套用。

| 項目 | 原本的問題 | 修正 |
|---|---|---|
| 睡眠 | 闔上螢幕後當機 | 睡眠前卸下 Thunderbolt 與 Wi-Fi，醒來再接回，並使用 s2idle。USB-C 外接硬碟會先卸載，如果還在使用，電腦就不會睡眠 |
| 睡眠 | T1 晶片每 40 分鐘喚醒電腦一次 | 睡眠腳本關閉它的喚醒功能；點 Touch Bar 不再能喚醒電腦 |
| 休眠 | 醒來後 Touch Bar 不亮 | 休眠改用 `shutdown` 模式，不用 `platform`。和睡眠一樣會先卸載 USB-C 硬碟 |
| 喇叭驅動 | 完全沒有聲音 | [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro) 加上 PR #238、#249，並關閉音效省電 |
| 喇叭驅動 | 睡眠時如果有程式佔著喇叭（播放器暫停中也算），醒來後沒有聲音 | 修補驅動，每次醒來都重新設定喇叭 |
| 麥克風 | 停止播放幾秒後錄音會中斷，而且沒有錯誤訊息；輸入音量的設定也沒有作用 | 修補喇叭驅動。這台的輸入音量設 80% 適合一般說話 |
| 喇叭音質 | 單薄、低音不足 | Apple 的喇叭參數（layout 57），來自 [mbp143-audio](https://github.com/dnlbtz/mbp143-audio) |
| Touch Bar | 預設顯示媒體鍵 | 改成預設顯示 F1 到 F12 |
| Touch Bar | 睡眠醒來後不亮，或有亮但按了沒反應 | 修補驅動，醒來時恢復顯示和按鍵 |
| 中/英 鍵 | 沒有作用 | 切換輸入法（手動加入，見下方） |
| Cmd+Z | 沒有作用 | 復原。終端機除外，因為那裡的 Ctrl+Z 會暫停正在執行的程式（手動加入，見下方） |
| 觸控板 | 沒有 macOS 那種三指拖曳；單指輕點後停留會變成長壓 | 可以三指拖曳，單指輕點後拖曳已關閉，原本的三指手勢改用四指（手動加入，見下方） |

## 安裝

1. 先裝 Touch Bar 驅動和 Wi-Fi 校正檔。兩者都來自
   [sloik/omarchy-macbookpro13-3-t1](https://github.com/sloik/omarchy-macbookpro13-3-t1)
   （我對照的版本是 `50b45d5`），請照那邊的說明操作。Wi-Fi 校正檔裡有你電腦的 MAC 位址，所以沒有放進這個專案。
2. 用一般使用者執行，再重新開機：

   ```bash
   ./install.sh
   ```

3. **第一次播放前先把音量調低。**

如果系統更新後 Touch Bar 和聲音都不見了，就是驅動沒有替新核心編譯。再執行一次 `./install.sh`，然後重新開機。
我遇過這個狀況，因為 Omarchy 清理未使用的套件時移除了 `dkms`；現在 `install.sh` 會把它標記為需要保留。

### 鍵盤與觸控板

把 `hypr/input-additions.lua` 的內容加到 `~/.config/hypr/input.lua` 最後，並移除原本的 `caps:escape` 那一行。
要用 Cmd+Z，把 `hypr/bindings-additions.lua` 的內容加到 `~/.config/hypr/bindings.lua` 最後。
三指拖曳還需要在 `~/.config/hypr/hyprland.lua` 啟用 `omarchy_default_gestures = false`。
之後用 `hyprctl reload` 和 `hyprctl configerrors` 檢查。

### 選用：接電源時闔上螢幕也睡眠

接著電源時，Omarchy 闔上螢幕不會睡眠，免得你用外接螢幕到一半電腦睡著。
如果你不會這樣用，可以執行下面的指令，讓它照樣睡眠。重新開機後生效：

```bash
sudo install -Dm644 optional/90-lid-suspend.conf /etc/systemd/logind.conf.d/90-lid-suspend.conf
```

### 選用：用電池時闔上螢幕就休眠

這台睡眠時還是很耗電：充飽的電池不到 12 小時就沒電，大約 4 W。休眠會把記憶體存到 SSD 再關機。
醒來要重新走一次開機流程，包括輸入磁碟密碼。

先執行 `./install.sh`，再設定休眠（會建立和記憶體一樣大的 swap 檔），然後重新開機：

```bash
omarchy-hibernation-setup
# 重新開機後，先用 systemctl hibernate 測一次，再執行：
sudo install -Dm644 optional/91-lid-hibernate.conf /etc/systemd/logind.conf.d/91-lid-hibernate.conf
sudo systemctl reload systemd-logind
# 電量剩 10% 就休眠，而不是等到 2% 才睡眠
sudo install -Dm644 optional/90-hibernate.conf /etc/UPower/UPower.conf.d/90-hibernate.conf
sudo systemctl restart upower
```

接電源時的闔蓋設定不變。如果插著電闔上螢幕、之後才拔電源，電腦可能仍是一般睡眠，會繼續耗電（尚未測試）。

## 喇叭參數為什麼適用

這台韌體裡的 `layout-id` 是 `39 00 00 00`，也就是 57。mbp143-audio 是為 MacBookPro14,3 寫的，那台用的也是 57。
要確認自己的機器，可在開機參數暫時加上 `dump_apple_properties`，開機後執行：

```bash
journalctl -k -b | grep -A1 'property: layout-id'
```

`patches/mbp143-audio.patch` 拿掉了麥克風處理，因為它可能讓內建麥克風靜音
（[上游 issue #1](https://github.com/dnlbtz/mbp143-audio/issues/1)）。

## 尚未測試

- 在全新系統上完整執行 `install.sh`（我是在一台電腦上一項一項裝好的）
- 插拔耳機時的自動切換，以及高音量
- 耳機麥克風。從驅動程式碼來看，用它錄音時，停止播放後很可能還是會中斷
- 休眠一整晚、插電闔上螢幕後才拔電源，以及電量剩 10% 時自動休眠。`shutdown` 模式目前成功過兩次：插電時用 `systemctl hibernate` 一次，用電池闔上螢幕一次
- 插著耳機睡眠，醒來後耳機還有沒有聲音
- 接著真正的 USB-C 外接硬碟睡眠。用模擬磁碟測過：會正常卸載，加密磁碟會上鎖，使用中的磁碟會擋下睡眠

## 不能用

- deep（S3）睡眠模式：大約 4 秒後會自己醒來，而且 USB-C 孔要重新開機才會恢復

## 移除

先暫停所有播放，並把音量調低。移除調校後，喇叭就沒有分頻和過熱保護了。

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

完成後重新開機。如果也要移除休眠，執行 `omarchy-hibernation-remove`。

## 授權

MIT，但以下檔案沿用上游的授權：

- `system/usr/lib/systemd/system-sleep/90-mbp-sleep`：GPL-2.0，改自 [mihneadevries/mbp14-3-linux-sleep-fix](https://github.com/mihneadevries/mbp14-3-linux-sleep-fix)
- `patches/snd_hda_macbookpro.patch`：沿用 snd_hda_macbookpro 的 GPL-2.0
- `patches/apple-ib-drv.patch`：沿用 [t1-touchbar](https://github.com/AJ-dev-i60/t1-touchbar) 驅動的 GPL-2.0，修法參考 [creolben/macbook-t1-touchbar#1](https://github.com/creolben/macbook-t1-touchbar/pull/1)
- `patches/mbp143-audio.patch`：MIT，Copyright (c) 2026 Daniel Betz
