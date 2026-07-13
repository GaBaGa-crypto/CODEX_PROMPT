# GB10 (NVIDIA DGX Spark) SSH 遠端連線與工作管理員設定指南

適用環境：NVIDIA GB10 Grace Blackwell（DGX Spark），系統為 DGX OS（基於
Ubuntu 24.04 LTS 的 ARM64 版本）。以下所有指令除非特別註明，都是在 GB10
本機的終端機執行。

---

## 1. 在 GB10 上啟用 SSH 伺服器

DGX OS 通常已預裝 `openssh-server`，先確認狀態：

```bash
systemctl status ssh
```

若未安裝或未啟用：

```bash
sudo apt update
sudo apt install -y openssh-server
sudo systemctl enable --now ssh
```

確認防火牆（若有啟用 ufw）放行 SSH：

```bash
sudo ufw allow OpenSSH
sudo ufw status
```

查詢 GB10 的 IP 與主機名稱，之後從其他電腦連線會用到：

```bash
hostname          # 例如 spark-xxxx
ip -4 addr show   # 找出區網 IP，例如 192.168.1.50
```

## 2. 從你的電腦（客戶端）連線

### 2.1 基本連線

```bash
ssh <你的GB10使用者名稱>@<GB10的IP>
# 或使用 mDNS 主機名稱（同區網、GB10 預設有 avahi）：
ssh <使用者名稱>@<hostname>.local
```

### 2.2 設定 SSH 金鑰（免密碼登入，建議）

在**你的電腦**上執行：

```bash
# 若還沒有金鑰，先產生一把（一路 Enter 即可）
ssh-keygen -t ed25519

# 把公鑰複製到 GB10
ssh-copy-id <使用者名稱>@<GB10的IP>
```

之後 `ssh` 連線就不需要輸入密碼。

### 2.3 在 `~/.ssh/config` 建立別名（建議）

在**你的電腦**編輯 `~/.ssh/config`，加入：

```sshconfig
Host gb10
    HostName 192.168.1.50        # 改成你的 GB10 IP 或 hostname.local
    User your-username           # 改成你的 GB10 使用者名稱
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60       # 保持連線不逾時
    ServerAliveCountMax 3
```

之後只要打 `ssh gb10` 就能連上，VS Code Remote-SSH 也會自動讀到這個別名。

### 2.4 VS Code / Cursor 遠端開發

1. 安裝擴充功能「Remote - SSH」。
2. `F1` → `Remote-SSH: Connect to Host...` → 選 `gb10`。
3. 第一次連線會在 GB10 上自動安裝 VS Code Server（ARM64），完成後即可
   直接在 GB10 上開資料夾、寫程式、開終端機。

### 2.5 （選用）跨網路連線：Tailscale

若想在區網以外（例如外出時）連回 GB10，最簡單的做法是 Tailscale：

```bash
# 在 GB10 上
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```

在你的電腦也安裝 Tailscale 並登入同一帳號，之後用 Tailscale 分配的
IP（100.x.x.x）或機器名稱即可 `ssh`，不需要設定路由器連接埠轉發。

## 3. SSH 基本安全性強化（建議）

確認金鑰登入正常後，編輯 GB10 的 `/etc/ssh/sshd_config`（或在
`/etc/ssh/sshd_config.d/` 新增設定檔）：

```
PasswordAuthentication no    # 只允許金鑰登入
PermitRootLogin no           # 禁止 root 直接登入
```

套用設定：

```bash
sudo systemctl restart ssh
```

> 注意：改成 `PasswordAuthentication no` 之前，務必先確認 2.2 的金鑰
> 登入已經可以成功連線，否則會把自己鎖在門外。

## 4. 工作管理員／系統監控工具

### 4.1 安裝

```bash
sudo apt update
sudo apt install -y htop nvtop
```

### 4.2 htop — CPU / 記憶體 / 程序監控

```bash
htop
```

常用操作：

| 按鍵 | 功能 |
|------|------|
| `F6` | 選擇排序欄位（CPU%、MEM% 等） |
| `F4` | 過濾程序（輸入關鍵字） |
| `F9` | 對選取的程序送出訊號（結束程序） |
| `F5` | 樹狀顯示 |
| `q`  | 離開 |

GB10 是 20 核心 Grace CPU（10× Cortex-X925 + 10× Cortex-A725），htop
會顯示全部 20 個核心的即時負載。

### 4.3 nvtop — GPU 監控

```bash
nvtop
```

顯示 Blackwell GPU 的使用率、記憶體、溫度、功耗，以及每個使用 GPU 的
程序。GB10 為 CPU/GPU 統一記憶體（128 GB coherent memory），nvtop 顯示
的 GPU 記憶體用量即是從統一記憶體中配置的部分。

也可以搭配 NVIDIA 內建工具：

```bash
nvidia-smi            # 一次性快照
watch -n 1 nvidia-smi # 每秒更新
```

### 4.4 （建議）tmux — 讓工作在斷線後繼續執行

透過 SSH 跑長時間任務（例如模型訓練）時，建議用 tmux，斷線後工作不會
中斷：

```bash
sudo apt install -y tmux

tmux new -s train     # 建立名為 train 的工作階段
# ... 在裡面執行長時間任務 ...
# 按 Ctrl+b 再按 d 離開（工作繼續在背景執行）

tmux attach -t train  # 重新連上
tmux ls               # 列出所有工作階段
```

## 5. 一鍵設定腳本

本 repo 提供 `scripts/gb10_setup.sh`，在 GB10 上執行即可完成第 1 與
第 4 節的安裝與啟用：

```bash
bash scripts/gb10_setup.sh
```

腳本內容只做：安裝/啟用 openssh-server、安裝 htop / nvtop / tmux、
顯示本機 IP 與 hostname 供客戶端連線使用。不會修改 sshd 安全設定
（第 3 節請確認金鑰可用後再手動進行）。

## 6. 快速檢查清單

- [ ] GB10 上 `systemctl status ssh` 為 active (running)
- [ ] 從自己的電腦 `ssh <user>@<ip>` 可以登入
- [ ] `ssh-copy-id` 完成，金鑰登入免密碼
- [ ] `~/.ssh/config` 已建立 `gb10` 別名
- [ ] `htop`、`nvtop` 可正常執行
- [ ] （選用）VS Code Remote-SSH 可連線
- [ ] （選用）Tailscale 可從外網連回
- [ ] （確認金鑰可用後）已關閉密碼登入
