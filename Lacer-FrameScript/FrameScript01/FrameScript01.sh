#!/bin/bash
# ==============================================================================
# FrameScript01_Absolute - VERSÃO FINAL (Sintaxe Blindada e Conflitos Resolvidos)
# Alvo: Acer Nitro V15 | Ubuntu 26.04 LTS | RTX 4050 | Kernel 7.0
# ==============================================================================
set -e

# Logging Automático
LOG_FILE="setup_absolute_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "=== INICIANDO TRANSFORMAÇÃO ABSOLUTA DO SISTEMA ==="

echo "[1/8] Limpeza e Preparação (Debloat)..."
sudo apt-get remove --purge -y gnome-mahjongg gnome-mines gnome-sudoku aisleriot
sudo apt-get autoremove -y
sudo apt-get update && sudo apt-get upgrade -y
sudo apt-get install -y git build-essential linux-headers-$(uname -r) dkms curl ca-certificates lzip sqlite3 brightnessctl epiphany-browser software-properties-gtk

echo "[2/8] Estabilização do Kernel e GRUB (Fix HDMI/Freeze)..."
sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash nvidia-drm.modeset=1 ibt=off"/' /etc/default/grub
sudo update-grub

echo "[3/8] Implementação de Drivers NVIDIA 595 e CUDA..."
sudo apt-get install -y nvidia-driver-595 cuda-toolkit

echo "[4/8] Correção de Suspensão (Sleep Fix)..."
set +e
sudo systemctl disable nvidia-suspend.service nvidia-hibernate.service nvidia-resume.service 2>/dev/null
set -e

echo "[5/8] Controle de Hardware (DAMX + Permissões)..."
# Resolve bug da bateria: Remove arquivo manual para o DAMX assumir o controle nativo
sudo rm -f /etc/modprobe.d/acer-wmi-battery.conf

# Garante permissões para a Tecla Nitro e Sensores
sudo usermod -aG input $USER
sudo usermod -aG linuwu_sense $USER

if lsmod | grep -q acer_wmi; then sudo rmmod acer_wmi; fi
curl -fsSL https://raw.githubusercontent.com/PXDiv/Div-Acer-Manager-Max/main/scripts/remoteSetup.sh -o /tmp/setup.sh
chmod +x /tmp/setup.sh
sudo /tmp/setup.sh

# Mapeamento da Tecla Nitro física
set +e
curl -fsSL https://raw.githubusercontent.com/PXDiv/Div-Acer-Manager-Max/main/scripts/MapNitroButton.sh | sudo bash 2>/dev/null
set -e

echo "[6/8] Stack de Inteligência Artificial Local..."
echo ">>> AVISO: O download dos modelos IA (GBs) pode demorar. NÃO interrompa. <<<"
sudo snap install lemonade-server
sudo snap install lemonade-desktop
sudo snap install deepseek-r1 --beta
sudo snap install gemma3

echo "[7/8] Gerando Verificador com Auto-Reparo..."
cat << 'EOF' > ~/verificar_sistema.sh
#!/bin/bash
echo "=== AUDITORIA E AUTO-REPARO NITRO V15 ==="
if nvidia-smi | grep -q "595"; then echo "[OK] GPU NVIDIA Ativa"; else echo "[FALHA] GPU Inativa"; fi

if lsmod | grep -q linuwu_sense; then echo "[OK] Controle Térmico Ativo"; else 
    echo "[!] Módulo térmico inativo. Tentando carregar..."; sudo modprobe linuwu_sense 2>/dev/null; fi

if groups | grep -q "input"; then echo "[OK] Permissões de Hardware Ativas"; else 
    echo "[FALHA] Reinicie o computador para ativar a Tecla Nitro"; fi

if snap list | grep -q lemonade; then echo "[OK] IA Online"; else echo "[FALHA] Erro na IA"; fi
echo "========================================="
EOF
chmod +x ~/verificar_sistema.sh

echo "[8/8] Gerando Desinstalador Total..."
cat << 'EOF' > desinstalar_tudo.sh
#!/bin/bash
sudo snap remove deepseek-r1 gemma3 lemonade-server lemonade-desktop
sudo apt-get purge -y nvidia-driver-595 cuda-toolkit epiphany-browser software-properties-gtk
sudo sed -i 's/ibt=off//g' /etc/default/grub
sudo update-grub
echo "Sistema resetado. Reinicie."
EOF
chmod +x desinstalar_tudo.sh

echo "--------------------------------------------------------------------------------"
echo "=== PROCESSO CONCLUÍDO! REINICIE O NOTEBOOK AGORA. ==="
