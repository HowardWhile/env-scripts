<div align="center">

# env-scripts

**Ubuntu 與 ROS 2 一鍵環境設定腳本。**

[![Ubuntu](https://img.shields.io/badge/OS-Ubuntu-E95420?logo=ubuntu&logoColor=white)](#一鍵安裝腳本)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

</div>

> [!IMPORTANT]
> 適用 Ubuntu，需 `sudo` 與網路。腳本會安裝套件並修改 `~/.bashrc`、`~/.tmux.conf` 或桌面設定，執行前先看腳本內容。

## 一鍵安裝腳本

| # | 腳本 | 用途 | 結果 |
| :-: | --- | --- | --- |
| **1** | [RosTeamWorkspace (RTW)](#1-rosteamworkspace-rtw) | ROS 2 團隊工作環境 | RTW shell workflow、workspace 指令、附移除腳本 |
| **2** | [`lazy-stage` Agent Skill](#2-lazy-stage-agent-skill) | AI 輔助 Git stage 與 commit 訊息 | 全域安裝 `/lazy-stage`（不自動 commit） |
| **3** | [tmux 開發環境](#3-tmux-開發環境) | 終端多工配置 | `Ctrl+a` prefix、滑鼠支援、快速切格 |
| **4** | [GNOME 顯示桌面啟動器](#4-gnome-顯示桌面啟動器) | Dock 顯示桌面按鈕 | 一鍵切換顯示／還原桌面 |
| **5** | [GNOME Vitals 抬頭顯示](#5-gnome-vitals-抬頭顯示) | 頂部列系統狀態抬頭顯示 | 顯示溫度、CPU、記憶體、網路與磁碟狀態、支援 `--uninstall` |

<details>
<summary>先 clone 檢查再執行（取代 <code>wget | bash</code>）</summary>

```bash
git clone https://github.com/HowardWhile/env-scripts.git
cd env-scripts
sed -n '1,240p' install_ros_team_workspace.sh
bash install_ros_team_workspace.sh
```

</details>

---

### 1. RosTeamWorkspace (RTW)

安裝 [b-robotized/ros_team_workspace](https://github.com/b-robotized/ros_team_workspace) 至 `~/apps/ros_team_workspace`，設定 `~/.ros_team_ws_rc` 與 `~/.bashrc` 自動載入。

- **需求**：Ubuntu 24.04+（舊版盡力支援）、`sudo` 安裝缺少的 `git`。
- **設定**：保留 `~/apps/ros_team_workspace`；寫入目前 `ROS_DOMAIN_ID`（未設則 `0`）；註解 `ROS_STATIC_PEERS`；既有 `~/.ros_team_ws_rc` 先備份；詢問 terminal coloring（預設關閉）。

```bash
wget -qO- https://raw.githubusercontent.com/HowardWhile/env-scripts/refs/heads/develop/install_ros_team_workspace.sh | bash
```

**驗證與常用指令**

```bash
source ~/.bashrc
setup-ros-workspace ~/workspaces/ros/ws_ros jazzy
# 重開 terminal 後：
_ws_ros && rosdepi && rosd && cb
```

| 指令 | 用途 | 對應動作 |
| --- | --- | --- |
| `_ws_ros` | 啟用 workspace | `source ~/workspaces/ros/ws_ros/install/setup.bash` |
| `rosdepi` | 安裝缺少的 rosdep 相依 | `rosdep install -r -y -i --from-paths "$ROS_WS/src"` |
| `rosd` | 進入 workspace 目錄 | `cd "$ROS_WS"` |
| `cb` | 建置 workspace | `colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_EXPORT_COMPILE_COMMANDS=ON` |

**移除 RTW**（互動確認並先備份；不刪其他位置的 ROS workspaces）：

```bash
wget -qO- https://raw.githubusercontent.com/HowardWhile/env-scripts/refs/heads/develop/uninstall_ros_team_workspace.sh | bash
```

---

### 2. `lazy-stage` Agent Skill

從 [HowardWhile/skills](https://github.com/HowardWhile/skills) 免互動全域安裝 `lazy-stage` [Agent Skill](https://github.com/vercel-labs/skills)（`-g -y`）。缺少 `npx` 時先載入 `nvm`，仍缺則以 `apt` 安裝 `nodejs` 與 `npm`。

```bash
wget -qO- https://raw.githubusercontent.com/HowardWhile/env-scripts/refs/heads/develop/install_lazy_stage.sh | bash
```

安裝後在支援 Agent Skills 的工具中執行 `/lazy-stage`：自動 stage 變更並以熟悉語言產生 commit 訊息（不自動 commit）。

---

### 3. tmux 開發環境

安裝 `tmux` 與 `xclip`，下載 Gist 設定至 `~/.tmux.conf`；若 tmux 執行中會自動重載。

> [!WARNING]
> 會覆寫既有 `~/.tmux.conf`，有自訂設定先備份。

```bash
wget -qO- https://raw.githubusercontent.com/HowardWhile/env-scripts/refs/heads/develop/setup_tmux_ubuntu.sh | bash
```

- 滑鼠模式、反白複製
- <kbd>Alt</kbd> + 方向鍵切 pane；<kbd>Shift</kbd> + 方向鍵切 window
- prefix 改為 <kbd>Ctrl</kbd> + <kbd>a</kbd>；再按 <kbd>|</kbd> 垂直切、<kbd>-</kbd> 水平切

![tmux 設定完成後的畫面](./pic/README/image-20260515171258378.png)

---

### 4. GNOME 顯示桌面啟動器

缺少時安裝 `wmctrl`，建立 `~/.local/share/applications/show-desktop.desktop` 並釘選至 GNOME Dock，點擊切換顯示／還原桌面。

```bash
wget -qO- https://raw.githubusercontent.com/HowardWhile/env-scripts/refs/heads/develop/install_show_desktop.sh | bash
```

![GNOME Dock 上的 Show Desktop 啟動器](./pic/README/image-20260515170956510.png)

---

### 5. GNOME Vitals 抬頭顯示

安裝 `gir1.2-gtop-2.0`、`lm-sensors` 與 `gnome-shell-extension-manager`，並安裝啟用 [Vitals](https://github.com/corecoding/Vitals)（`Vitals@CoreCoding.com`）：桌面環境下優先呼叫 GNOME 原生安裝對話框（點一下即刻生效、免登出）；無桌面或加 `-y` 時改從 [GNOME Extensions](https://extensions.gnome.org/extension/1460/vitals/) 下載對應版本 zip 安裝。

```bash
wget -qO- https://raw.githubusercontent.com/HowardWhile/env-scripts/refs/heads/develop/install_vitals.sh | bash
```

- **純 CLI 安裝（無桌面／加 `-y`）**：Wayland 首次安裝需登出再登入（X11 可按 `Alt+F2` → 輸入 `r` → `Enter`），再執行 `gnome-extensions enable Vitals@CoreCoding.com`。
- **偵測硬體感測器（選用）**：若未顯示溫度或風扇轉速，可執行 `sudo sensors-detect --auto`。

**移除 Vitals**（移除擴充套件，並互動確認是否重設 dconf 設定與移除相依套件；加 `-y` 可免互動）：

```bash
wget -qO- https://raw.githubusercontent.com/HowardWhile/env-scripts/refs/heads/develop/install_vitals.sh | bash -s -- --uninstall
```

---

## 貢獻與授權

Issue 附上 Ubuntu 版本、腳本名稱與完整錯誤輸出。PR 前執行：

```bash
bash -n *.sh
git diff --check
```

以 [MIT License](./LICENSE) 授權。
