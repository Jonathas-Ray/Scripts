#!/bin/sh
set -e

# ============================================
# limpar-antes-de-remasterizar.sh
# Roda DENTRO do Puppy, ANTES de usar
# "Menu > Setup > Remaster Puppy live-CD"
# (remasterpup2), pra não vazar characteristicas
# desta máquina específica pra ISO nova.
#
# Remove (não regenera) chaves SSH do host e
# regras udev de rede persistente. Cada máquina
# que der boot na ISO remasterizada vai gerar as
# suas próprias na primeira vez.
#
# LEMBRE: no assistente do remasterpup2, responda
# "Não" quando ele perguntar sobre customizações
# de hardware (mouse/teclado/vídeo) e sobre
# customizar o diretório /etc. Isso é tão
# importante quanto rodar este script.
# ============================================

echo "== Removendo chaves SSH do host (serão geradas de novo em cada máquina) =="
if ls /etc/ssh/ssh_host_* >/dev/null 2>&1; then
    rm -v /etc/ssh/ssh_host_*
else
    echo "Nenhuma chave SSH encontrada em /etc/ssh/. Nada a fazer."
fi

echo
echo "== Removendo regras udev de rede persistente (MAC -> nome de interface) =="
if [ -f /etc/udev/rules.d/70-persistent-net.rules ]; then
    rm -v /etc/udev/rules.d/70-persistent-net.rules
else
    echo "Não encontrado (Puppy moderno normalmente não usa isso). Nada a fazer."
fi

echo
echo "== Concluído. =="
echo "Agora vá em Menu > Setup > Remaster Puppy live-CD e responda 'Não'"
echo "quando perguntar sobre customizações de hardware e sobre o /etc."
