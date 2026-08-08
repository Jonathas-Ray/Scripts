#!/bin/sh
set -e

# ============================================
# instalar-synaptic.sh (Puppy Linux / FossaPup64)
# FossaPup64 já vem com loja de apps nativa: PPM
# (Menu > Setup > Puppy Package Manager, GUI
# completa nos repos do Ubuntu Focal) e QuickPet
# (destaques com 1 clique). Este script é opcional,
# só pra quem quer uma cara mais parecida com o
# Software Manager do Mint/Ubuntu (que também usa
# Synaptic por baixo).
# ============================================

if command -v synaptic >/dev/null 2>&1; then
    echo "Synaptic já está instalado."
    exit 0
fi

instalar_pkg() {
    apt-get install -y "$@" 2>/dev/null || pkg install -y "$@"
}

echo "== Instalando Synaptic =="
if ! command -v apt-get >/dev/null 2>&1; then
    echo "ERRO: apt-get não encontrado."
    exit 1
fi

apt-get update 2>/dev/null || true
instalar_pkg synaptic

if command -v synaptic >/dev/null 2>&1; then
    echo "== Synaptic instalado. Acesse em Menu > System > Synaptic Package Manager =="
else
    echo "ERRO: instalação não completou. Confira mensagens acima."
    exit 1
fi
