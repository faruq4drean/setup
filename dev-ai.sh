#!/usr/bin/env bash
# =====================================================================
# dev-ai.sh
# Setup lingkungan development AI/ML di Arch Linux.
# Stack: Ollama (LLM lokal, CPU) + Python ML/DL (PyTorch CPU, Jupyter, dll)
#
# CATATAN HARDWARE: GT 640 & iGPU Vega (Ryzen 3400G) tidak didukung
# untuk CUDA/ROCm modern -> semua di sini berjalan CPU-only.
# Model besar / training berat akan lambat; cocok untuk belajar,
# prototyping, dan model kecil (3B-8B, quantized).
#
# Jalankan sebagai USER BIASA (bukan root, tapi butuh sudo).
# =====================================================================
set -euo pipefail

if [ "$EUID" -eq 0 ]; then
    echo "!! Jangan jalankan sebagai root."
    exit 1
fi

echo ">>> Update sistem..."
sudo pacman -Syu --noconfirm

echo ">>> Pastikan yay (AUR helper) tersedia..."
if ! command -v yay &> /dev/null; then
    tmpdir=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$tmpdir/yay"
    (cd "$tmpdir/yay" && makepkg -si --noconfirm)
    rm -rf "$tmpdir"
fi

# ---------------------------------------------------------------------
# Ollama - LLM lokal
# ---------------------------------------------------------------------
echo ">>> Install Ollama..."
if pacman -Si ollama &> /dev/null; then
    sudo pacman -S --needed --noconfirm ollama
else
    yay -S --needed --noconfirm ollama-bin
fi
sudo systemctl enable --now ollama

echo ">>> Pull model kecil yang ramah CPU (bisa ditambah nanti)..."
sleep 2  # kasih waktu service ollama start
ollama pull llama3.2:3b || echo "    (gagal pull, coba manual nanti: ollama pull llama3.2:3b)"
ollama pull qwen2.5:3b || echo "    (gagal pull, coba manual nanti: ollama pull qwen2.5:3b)"

# ---------------------------------------------------------------------
# Python ML/DL environment
# ---------------------------------------------------------------------
echo ">>> Install Python + venv tools..."
sudo pacman -S --needed --noconfirm python python-pip python-virtualenv base-devel

AI_ENV_DIR="$HOME/ai-env"
echo ">>> Membuat virtualenv Python di $AI_ENV_DIR ..."
python -m venv "$AI_ENV_DIR"
source "$AI_ENV_DIR/bin/activate"

echo ">>> Install PyTorch (CPU build) + library ML/DL umum..."
pip install --upgrade pip
pip install torch --index-url https://download.pytorch.org/whl/cpu
pip install \
    numpy pandas scikit-learn matplotlib seaborn \
    jupyterlab notebook ipywidgets \
    transformers datasets sentence-transformers accelerate \
    langchain langchain-community \
    openai anthropic \
    huggingface_hub python-dotenv

deactivate

# tambahkan alias biar gampang aktivasi env
ALIAS_LINE="alias ai-env='source $AI_ENV_DIR/bin/activate'"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ -f "$rc" ] && ! grep -qF "$ALIAS_LINE" "$rc"; then
        echo "$ALIAS_LINE" >> "$rc"
    fi
done

echo ""
echo "=========================================================="
echo " AI/ML dev environment selesai."
echo ""
echo "   Ollama       : aktif di http://localhost:11434"
echo "                  coba: ollama run llama3.2:3b"
echo ""
echo "   Python venv  : $AI_ENV_DIR"
echo "                  aktifkan dengan alias: ai-env"
echo "                  (reload shell dulu / source ~/.bashrc)"
echo "                  lalu: jupyter lab"
echo ""
echo " Ingat: semua inference/training di sini CPU-only karena GT 640"
echo " & iGPU Vega tidak support CUDA/ROCm modern. Untuk model besar,"
echo " pertimbangkan API (OpenAI/Anthropic) atau cloud GPU."
echo "=========================================================="
