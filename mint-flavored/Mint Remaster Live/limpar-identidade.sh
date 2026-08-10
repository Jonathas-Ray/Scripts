#!/bin/sh
set -e

# ============================================
# limpar-identidade.sh
# Roda DENTRO do chroot (preparar-build.sh), ANTES
# de sair dele e remontar a ISO. Equivalente ao
# limpar-antes-de-remasterizar.sh do Puppy: remove
# características desta extração específica pra elas
# não vazarem pra ISO nova. Cada máquina real vai
# gerar as suas próprias na primeira inicialização.
# ============================================

echo "== Removendo chaves SSH do host =="
rm -vf /etc/ssh/ssh_host_* 2>/dev/null || echo "Nenhuma chave SSH encontrada."

echo
echo "== Removendo machine-id (será regenerado no primeiro boot de cada máquina) =="
rm -vf /etc/machine-id /var/lib/dbus/machine-id
touch /etc/machine-id

echo
echo "== Removendo regras udev de rede persistente =="
rm -vf /etc/udev/rules.d/70-persistent-net.rules 2>/dev/null || echo "Não encontrado."

echo
echo "== Removendo conexões salvas do NetworkManager (Wi-Fi/senhas desta rede) =="
rm -vrf /etc/NetworkManager/system-connections/* 2>/dev/null || true

echo
echo "== Limpando histórico de shell e logs =="
rm -vf /root/.bash_history /home/*/.bash_history 2>/dev/null || true
find /var/log -type f -exec sh -c 'echo > "$1"' _ {} \; 2>/dev/null || true

echo
echo "== Limpando cache do apt (reduz o tamanho da ISO) =="
apt-get clean

echo
echo "== Concluído. Pode sair do chroot ('exit') e rodar gerar-iso.sh. =="
