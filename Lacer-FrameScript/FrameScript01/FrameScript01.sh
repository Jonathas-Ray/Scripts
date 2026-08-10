#!/bin/bash
# ==============================================================================
# FrameScript01_Absolute - v2 (Linuwu-Sense resiliente a kernel via DKMS + stack de IA atual)
# Alvo: Acer Nitro V15 | Ubuntu 26.04 LTS | RTX 4050 | Kernel 7.0
# ==============================================================================
set -e

# Logging Automático
LOG_FILE="setup_absolute_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "=== INICIANDO TRANSFORMAÇÃO ABSOLUTA DO SISTEMA ==="

# mostra spinner com tempo decorrido enquanto $@ roda em background
spinner() {
    msg="$1"
    shift
    logfile="$(mktemp)"
    "$@" >"$logfile" 2>&1 &
    pid=$!
    sp='/-\|'
    i=0
    inicio=$(date +%s)
    while kill -0 "$pid" 2>/dev/null; do
        i=$(( (i + 1) % 4 ))
        frame=$(printf '%s' "$sp" | cut -c$((i + 1)))
        printf '\r%s %s (%ss)  ' "$msg" "$frame" "$(($(date +%s) - inicio))"
        sleep 0.2
    done
    if wait "$pid"; then
        status=0
    else
        status=$?
    fi
    if [ "$status" -eq 0 ]; then
        printf '\r%s OK (%ss)          \n' "$msg" "$(($(date +%s) - inicio))"
    else
        printf '\r%s FALHOU (%ss)          \n' "$msg" "$(($(date +%s) - inicio))"
    fi
    cat "$logfile"
    rm -f "$logfile"
    return "$status"
}

# pede a senha do sudo agora, em primeiro plano — o script inteiro usa sudo
# dentro do spinner (background), que engoliria o prompt de senha
sudo -v

echo "[1/8] Limpeza e Preparação (Debloat)..."
spinner "Removendo joguinhos padrão..." sudo apt-get remove --purge -y gnome-mahjongg gnome-mines gnome-sudoku aisleriot
spinner "Autoremove..." sudo apt-get autoremove -y
spinner "Atualizando lista de pacotes..." sudo apt-get update
spinner "Fazendo upgrade do sistema..." sudo apt-get upgrade -y
spinner "Instalando dependências base..." sudo apt-get install -y git build-essential linux-headers-$(uname -r) dkms curl ca-certificates lzip sqlite3 brightnessctl epiphany-browser software-properties-gtk

echo "[2/8] Estabilização do Kernel e GRUB (Fix HDMI/Freeze)..."
sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash nvidia-drm.modeset=1 ibt=off"/' /etc/default/grub
spinner "Atualizando GRUB..." sudo update-grub

echo "[3/8] Implementação de Drivers NVIDIA 595 e CUDA..."
spinner "Instalando driver NVIDIA + CUDA toolkit..." sudo apt-get install -y nvidia-driver-595 cuda-toolkit
# O pacote não coloca o nvcc/CUDA no PATH sozinho
if ! grep -q "/usr/local/cuda/bin" "$HOME/.bashrc" 2>/dev/null; then
    echo 'export PATH=/usr/local/cuda/bin:$PATH' >> "$HOME/.bashrc"
fi

echo "[4/8] Correção de Suspensão (Sleep Fix)..."
set +e
sudo systemctl disable nvidia-suspend.service nvidia-hibernate.service nvidia-resume.service 2>/dev/null
set -e

echo "[5/8] Controle de Hardware (DAMX + Linuwu-Sense via DKMS)..."
# O limite de bateria (~80%) é assumido nativamente pelo firmware/DAMX nesta máquina.
# Este arquivo, se existir, conflita com o controle nativo — por isso é removido.
sudo rm -f /etc/modprobe.d/acer-wmi-battery.conf

# Garante permissões para a Tecla Nitro e Sensores
sudo usermod -aG input $USER
sudo usermod -aG linuwu_sense $USER

if lsmod | grep -q acer_wmi; then sudo rmmod acer_wmi; fi

# Instala o DAMX-Daemon + GUI (o instalador oficial compila o Linuwu-Sense
# apenas para o kernel atual e NÃO usa DKMS - isso é corrigido no passo seguinte)
echo "Baixando instalador do DAMX..."
curl -fL --progress-bar https://raw.githubusercontent.com/PXDiv/Div-Acer-Manager-Max/main/scripts/remoteSetup.sh -o /tmp/setup.sh
chmod +x /tmp/setup.sh
spinner "Instalando DAMX-Daemon + GUI..." sudo /tmp/setup.sh

# Registra o Linuwu-Sense no DKMS para sobreviver a atualizações de kernel
# (sem isso, cada "apt upgrade" com kernel novo derruba o módulo e o DAMX
# passa a reportar "Detected laptop type: UNKNOWN")
LINUWU_VERSION="1.0"
LINUWU_SRC="/usr/src/linuwu-sense-$LINUWU_VERSION"
sudo dkms remove -m linuwu-sense -v "$LINUWU_VERSION" --all 2>/dev/null || true
sudo rm -rf "$LINUWU_SRC"
spinner "Clonando Linuwu-Sense..." sudo git clone --depth 1 https://github.com/0x7375646F/Linuwu-Sense.git "$LINUWU_SRC"
sudo bash -c "cat << EOF > $LINUWU_SRC/dkms.conf
PACKAGE_NAME=\"linuwu-sense\"
PACKAGE_VERSION=\"$LINUWU_VERSION\"
BUILT_MODULE_NAME[0]=\"linuwu_sense\"
BUILT_MODULE_LOCATION[0]=\"src\"
DEST_MODULE_LOCATION[0]=\"/kernel/drivers/platform/x86\"
MAKE[0]=\"make -C $LINUWU_SRC KVER=\\\$kernelver\"
CLEAN=\"make -C $LINUWU_SRC clean\"
AUTOINSTALL=\"yes\"
EOF"
sudo dkms add -m linuwu-sense -v "$LINUWU_VERSION"
spinner "Compilando módulo Linuwu-Sense (DKMS)..." sudo dkms build -m linuwu-sense -v "$LINUWU_VERSION"
sudo dkms install -m linuwu-sense -v "$LINUWU_VERSION"
sudo modprobe linuwu_sense

# Mapeamento da Tecla Nitro física
set +e
curl -fsSL https://raw.githubusercontent.com/PXDiv/Div-Acer-Manager-Max/main/scripts/MapNitroButton.sh | sudo bash 2>/dev/null
set -e

echo "[6/8] Fooocus (Stable Diffusion local via Docker) + Claude Code CLI..."
# Fooocus - GUI de geração de imagem, GPU passthrough via NVIDIA Container Toolkit
mkdir -p "$HOME/Imagens/Fooocus" "$HOME/fooocus-docker"
if [ ! -f "$HOME/fooocus-docker/docker-compose.yml" ]; then
cat << EOF > "$HOME/fooocus-docker/docker-compose.yml"
services:
  fooocus:
    image: ghcr.io/lllyasviel/fooocus:latest
    container_name: fooocus
    ports:
      - "7865:7865"
    volumes:
      - fooocus-data:/content/data
      - $HOME/Imagens/Fooocus:/content/data/outputs
    environment:
      - CMDARGS=--listen --always-low-vram
      - DATADIR=/content/data
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: all
              capabilities: [gpu]
    restart: "no"

volumes:
  fooocus-data:
EOF
fi
spinner "Baixando imagem e subindo o Fooocus (Docker)..." sh -c "cd '$HOME/fooocus-docker' && docker compose up -d"

# Claude Code CLI - via nvm/npm. Sem NENHUMA chave/token/senha embutida:
# a autenticação ("claude" na primeira execução) é feita manualmente pelo usuário.
export NVM_DIR="$HOME/.local/share/nvm"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
    echo "Baixando instalador do nvm..."
    curl -fL --progress-bar https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh -o /tmp/nvm-install.sh
    spinner "Instalando nvm..." bash /tmp/nvm-install.sh
    rm -f /tmp/nvm-install.sh
fi
# shellcheck disable=SC1091
. "$NVM_DIR/nvm.sh"
spinner "Instalando Node LTS (nvm)..." nvm install --lts
spinner "Instalando Claude Code CLI (npm)..." npm install -g @anthropic-ai/claude-code
echo ">>> Rode 'claude' e autentique manualmente (login via navegador) na primeira execução."

echo "[7/8] Gerando Verificador com Auto-Reparo..."
cat << 'EOF' > ~/verificar_sistema.sh
#!/bin/bash
echo "=== AUDITORIA E AUTO-REPARO NITRO V15 ==="
if nvidia-smi | grep -q "595"; then echo "[OK] GPU NVIDIA Ativa"; else echo "[FALHA] GPU Inativa"; fi

if lsmod | grep -q linuwu_sense; then
    echo "[OK] Controle Térmico Ativo"
else
    echo "[!] Módulo térmico inativo. Tentando carregar..."
    sudo modprobe linuwu_sense 2>/dev/null
    if lsmod | grep -q linuwu_sense; then
        echo "[OK] Recuperado via modprobe"
    else
        echo "[FALHA] Módulo ausente para o kernel atual ($(uname -r)). Rode: sudo dkms install -m linuwu-sense -v 1.0 -k $(uname -r)"
    fi
fi

if groups | grep -q "input"; then echo "[OK] Permissões de Hardware Ativas"; else
    echo "[FALHA] Reinicie o computador para ativar a Tecla Nitro"; fi

if systemctl is-active --quiet damx-daemon; then echo "[OK] DAMX Daemon Online"; else echo "[FALHA] DAMX Daemon inativo"; fi

if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^fooocus$"; then
    echo "[OK] Fooocus Online (http://localhost:7865)"
else
    echo "[!] Fooocus não está rodando. Tentando subir..."
    (cd "$HOME/fooocus-docker" && docker compose up -d) 2>/dev/null
fi

if command -v claude >/dev/null 2>&1; then echo "[OK] Claude Code CLI instalado"; else echo "[FALHA] Claude Code CLI ausente"; fi
echo "========================================="
EOF
chmod +x ~/verificar_sistema.sh

echo "[8/8] Gerando Desinstalador Total..."
cat << 'EOF' > ~/desinstalar_tudo.sh
#!/bin/bash
(cd "$HOME/fooocus-docker" && docker compose down) 2>/dev/null
npm uninstall -g @anthropic-ai/claude-code 2>/dev/null
sudo dkms remove -m linuwu-sense -v 1.0 --all 2>/dev/null
sudo rm -rf /usr/src/linuwu-sense-1.0
sudo apt-get purge -y nvidia-driver-595 cuda-toolkit epiphany-browser software-properties-gtk
sudo sed -i 's/ nvidia-drm.modeset=1 ibt=off//g; s/nvidia-drm.modeset=1 ibt=off//g' /etc/default/grub
sudo update-grub
echo "Sistema resetado. Reinicie."
EOF
chmod +x ~/desinstalar_tudo.sh

echo "--------------------------------------------------------------------------------"
echo "=== PROCESSO CONCLUÍDO! REINICIE O NOTEBOOK AGORA. ==="
