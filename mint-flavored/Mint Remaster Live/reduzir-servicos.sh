#!/bin/sh
set -e

# ============================================
# reduzir-servicos.sh (Linux Mint)
# Roda DENTRO do chroot criado pelo preparar-build.sh
# (Passo 2 — customizar, mesmo momento do
# configurar-firefox.sh e do setup.sh --preparar).
#
# Equivalente ao "boot limpo" do Windows: desativa só
# o que é discovery/conveniência automática, sem tirar
# capacidade nenhuma do sistema (dá pra reativar depois
# com 'systemctl unmask' + reinstalar/reabilitar, a
# qualquer momento, em qualquer máquina real).
#
# NÃO mexe em Bluetooth de propósito: essa ISO roda em
# máquinas variadas (Máquina A pendrive + Máquina B
# instalação), e numa que tenha Bluetooth e a pessoa
# queira usar depois, seria mais um passo manual pra
# reverter. cups/cups-browsed/avahi só custam RAM à toa
# em máquina sem impressora/descoberta de rede — baseado
# em discussão nos fóruns oficiais do Linux Mint.
# ============================================

echo "== Desativando descoberta de impressora/rede (systemctl mask) =="
for UNIT in cups.service cups.path cups.socket cups-browsed.service avahi-daemon.service avahi-daemon.socket; do
    if systemctl mask "$UNIT" 2>/dev/null; then
        echo "Mascarado: $UNIT"
    else
        echo "Pulei $UNIT (não encontrado ou já mascarado)"
    fi
done

echo
echo "== Desativando o mintwelcome no login (autostart) =="
WELCOME="/etc/xdg/autostart/mintwelcome.desktop"
if [ -f "$WELCOME" ]; then
    grep -q '^Hidden=true' "$WELCOME" || echo 'Hidden=true' >> "$WELCOME"
    echo "Desativado: $WELCOME"
else
    echo "Não encontrado: $WELCOME (pulei)"
fi

echo
echo "== Concluído =="
echo "Pra reverter em qualquer máquina real:"
echo "  sudo systemctl unmask cups.service cups.path cups.socket cups-browsed.service avahi-daemon.service avahi-daemon.socket"
echo "  e remover a linha 'Hidden=true' de $WELCOME"
