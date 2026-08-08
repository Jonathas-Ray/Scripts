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

echo "== Verificando dependências (curl) =="
if ! command -v curl >/dev/null 2>&1; then
    apt-get install -y curl 2>/dev/null || pkg install -y curl
fi

echo "== Instalando o Claude Code =="
if command -v claude >/dev/null 2>&1; then
    echo "Já está instalado ($(command -v claude))."
else
    curl -fsSL https://claude.ai/install.sh | bash
fi

echo
echo "== Abrindo o Claude Code pra login =="
echo "(vai abrir o navegador pra autenticar na sua conta Anthropic/Claude)"
echo

# garante que o PATH pega o binário recém-instalado nesta mesma sessão
export PATH="$HOME/.local/bin:$PATH"

exec claude
