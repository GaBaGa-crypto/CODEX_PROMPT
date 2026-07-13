#!/usr/bin/env bash
# GB10 (NVIDIA DGX Spark) SSH 與監控工具一鍵設定
# 用法：在 GB10 本機執行  bash scripts/gb10_setup.sh
set -euo pipefail

echo "==> 更新套件清單"
sudo apt update

echo "==> 安裝 openssh-server / htop / nvtop / tmux"
sudo apt install -y openssh-server htop nvtop tmux

echo "==> 啟用並啟動 SSH 服務"
sudo systemctl enable --now ssh

if command -v ufw >/dev/null 2>&1 && sudo ufw status | grep -q "Status: active"; then
  echo "==> ufw 已啟用，放行 OpenSSH"
  sudo ufw allow OpenSSH
fi

echo
echo "==> 完成。SSH 服務狀態："
systemctl --no-pager --lines=0 status ssh || true

echo
echo "==> 從其他電腦連線資訊："
echo "    主機名稱: $(hostname)  （同區網可用 $(hostname).local）"
echo "    IPv4 位址:"
ip -4 -brief addr show | awk '$1 != "lo" {print "      " $1 ": " $3}'
echo
echo "    連線範例: ssh $USER@$(hostname).local"
echo
echo "下一步（在你自己的電腦上）："
echo "  1. ssh-keygen -t ed25519          # 若還沒有金鑰"
echo "  2. ssh-copy-id $USER@<GB10的IP>   # 設定免密碼登入"
echo "  3. 詳見 docs/gb10-ssh-remote-setup.md"
