#!/bin/bash
set -e

echo "======================================"
echo "   XMR SOLO MINER - VPS MODE (REAL)   "
echo "======================================"

# ===============================
# Ganti Ke Alamat XMR Kamu
# ===============================
WALLET="8Bxk44BofmjDm1oxkPGSyJekZaNstBc8JRRDPtj6DepqemjszhmzZMsQGP2PC7Fj58c64xrxoS4xjR6MXebpWgek42pU5x7"
CPU_USAGE=90
THREADS=$(nproc)

DATA_DIR="$HOME/.bitmonero"
RPC_PORT=18081

# ===============================
# CHECK STORAGE
# ===============================
FREE_GB=$(df -BG "$HOME" | awk 'NR==2 {print $4}' | tr -d 'G')
if [ "$FREE_GB" -lt 180 ]; then
    echo "[!] STORAGE KURANG (${FREE_GB}GB). SOLO MINING TIDAK MUNGKIN"
    exit 1
fi

# ===============================
# INSTALL DEPENDENCIES
# ===============================
sudo apt update

if ! command -v monerod >/dev/null 2>&1; then
    echo "[+] Install monerod"
    sudo apt install -y monero
else
    echo "[✓] monerod OK"
fi

if ! command -v xmrig >/dev/null 2>&1; then
    echo "[+] Build XMRig"
    sudo apt install -y git build-essential cmake libuv1-dev libssl-dev hwloc
    git clone https://github.com/xmrig/xmrig.git
    cd xmrig
    mkdir build && cd build
    cmake ..
    make -j"$THREADS"
    sudo cp xmrig /usr/local/bin/
    cd ../..
else
    echo "[✓] xmrig OK"
fi

# ===============================
# START MONERO NODE
# ===============================
echo "[▶] Starting monerod (FULL NODE)"
sleep 2

monerod \
--data-dir "$DATA_DIR" \
--rpc-bind-ip 127.0.0.1 \
--rpc-bind-port $RPC_PORT \
--confirm-external-bind \
--prune-blockchain \
--db-sync-mode fast:async:1000 &
NODE_PID=$!

echo "[*] Waiting node initialization..."
sleep 15

# ===============================
# START SOLO MINING
# ===============================
echo "[▶] SOLO MINING STARTED"
echo "Wallet : $WALLET"
echo "Threads: $THREADS"
echo "CPU    : $CPU_USAGE%"
echo "CTRL+C to stop"
sleep 2

xmrig \
-o 127.0.0.1:$RPC_PORT \
-u "$WALLET" \
--daemon \
--threads="$THREADS" \
--max-cpu-usage="$CPU_USAGE" \
--randomx-mode=fast \
--huge-pages \
--donate-level=0

# ===============================
# CLEAN EXIT
# ===============================
trap "kill $NODE_PID" EXIT
