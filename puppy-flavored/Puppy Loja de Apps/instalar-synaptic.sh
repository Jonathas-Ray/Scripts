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

echo "== Instalando Synaptic =="
if ! command -v apt-get >/dev/null 2>&1; then
    echo "ERRO: apt-get não encontrado."
    exit 1
fi

spinner "Atualizando lista de pacotes..." sh -c 'apt-get update 2>/dev/null || true'
spinner "Instalando synaptic..." instalar_pkg synaptic

if command -v synaptic >/dev/null 2>&1; then
    echo "== Synaptic instalado. Acesse em Menu > System > Synaptic Package Manager =="
else
    echo "ERRO: instalação não completou. Confira mensagens acima."
    exit 1
fi
