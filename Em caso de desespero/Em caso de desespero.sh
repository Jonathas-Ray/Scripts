#!/bin/sh
set -e

# ============================================
# Em caso de desespero.sh
# Instala o Claude Code (assistente de terminal da
# Anthropic) nesta máquina e já abre o login, pra
# você ter ajuda interativa durante a configuração
# do Puppy/persistência/ISO.
#
# SEPARADO de propósito dos scripts de instalação de
# programas normais ("Puppy Loja de Apps"): isso NÃO
# pode ir pra dentro da ISO final — nem o programa
# nem o login ficam gravados em texto puro localmente
# (ficam em ~/.claude), e todo mundo que desse boot
# na ISO estaria usando SUA conta.
#
# Antes de remasterizar (gerar-iso.sh), remova isso
# com "Puppy Remaster Limpo/limpar-apos-gerar-iso.sh"
# (já cobre programa + credenciais).
# ============================================

# mostra spinner com tempo decorrido enquanto $@ roda em background
# (usado nos passos sem barra de progresso nativa: apt-get e o instalador)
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

echo "== Verificando dependências (curl) =="
if ! command -v curl >/dev/null 2>&1; then
    spinner "Instalando curl..." sh -c 'apt-get install -y curl 2>/dev/null || pkg install -y curl'
fi

echo "== Instalando o Claude Code =="
if command -v claude >/dev/null 2>&1; then
    echo "Já está instalado ($(command -v claude))."
else
    instalador="$(mktemp)"
    echo "Baixando instalador..."
    curl -fL --progress-bar -o "$instalador" https://claude.ai/install.sh
    chmod +x "$instalador"
    spinner "Instalando..." bash "$instalador"
    rm -f "$instalador"
fi

echo
echo "== Abrindo o Claude Code pra login =="
echo "(vai abrir o navegador pra autenticar na sua conta Anthropic/Claude)"
echo

# garante que o PATH pega o binário recém-instalado nesta mesma sessão
export PATH="$HOME/.local/bin:$PATH"

exec claude
