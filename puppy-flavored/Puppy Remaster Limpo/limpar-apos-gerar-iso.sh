#!/bin/sh
set -e

# ============================================
# limpar-apos-gerar-iso.sh
# Roda DEPOIS de gerar-iso.sh, e depois de você já
# ter conferido que a ISO gerada está boa (testada
# ou pelo menos copiada em lugar seguro).
#
# Apaga o que só foi necessário PRA GERAR a ISO e
# fica inútil (ou não pode ficar) depois: a pasta de
# build (puppylivecdbuild/, pode ter alguns GB),
# arquivos temporários do remasterpup2, os pacotes
# que só servem pra build (squashfs-tools,
# genisoimage, syslinux-utils), e o Claude Code
# ("Em caso de desespero.sh") com suas credenciais —
# esse último NÃO pode ir pra dentro da ISO de jeito
# nenhum (é login pessoal), então essa parte roda
# incondicionalmente, sem pedir confirmação.
#
# NÃO mexe na ISO final nem no backup automático já
# configurado — só limpa o "lixo" de build.
# ============================================

echo "== Removendo pasta de build do remaster =="
ESTADO="$HOME/.gerar-iso-ultima-pasta-build"
if [ -f "$ESTADO" ]; then
    PASTA_BUILD="$(cat "$ESTADO")"
    if [ -n "$PASTA_BUILD" ] && [ -d "${PASTA_BUILD}/puppylivecdbuild" ]; then
        du -sh "${PASTA_BUILD}/puppylivecdbuild" 2>/dev/null || true
        printf "Apagar %s/puppylivecdbuild ? (digite 'sim'): " "$PASTA_BUILD"
        read -r CONF
        if [ "$CONF" = "sim" ]; then
            rm -rf "${PASTA_BUILD:?}/puppylivecdbuild"
            echo "Removida."
        else
            echo "Mantida (você disse não)."
        fi
    else
        echo "Não encontrei ${PASTA_BUILD}/puppylivecdbuild. Talvez já tenha sido removida."
    fi
    rm -f "$ESTADO"
else
    echo "Não achei registro de qual foi a última pasta de build."
    echo "Procure manualmente por 'puppylivecdbuild' nos discos montados, se quiser apagar."
fi

echo
echo "== Removendo arquivos temporários do remasterpup2, se sobrou algum =="
rm -rf /tmp/schoices.txt /tmp/tag.txt /tmp/savedlg /tmp/allpkgs.files \
       /tmp/DISTRO_SPECSupdated /tmp/.gerar-iso-marcador /tmp/etc /tmp/root /tmp/var \
       2>/dev/null || true

echo
echo "== Removendo Claude Code (programa + login), se instalado =="
echo "(isso roda sem pedir confirmação: login pessoal não pode ir pra dentro da ISO)"
CLAUDE_BIN="$(command -v claude 2>/dev/null || true)"
if [ -n "$CLAUDE_BIN" ]; then
    rm -f "$CLAUDE_BIN"
    echo "Binário removido: $CLAUDE_BIN"
else
    echo "Binário do Claude Code não encontrado no PATH."
fi
rm -rf "$HOME/.claude" "$HOME/.claude.json" "$HOME/.local/share/claude" 2>/dev/null || true
npm uninstall -g @anthropic-ai/claude-code >/dev/null 2>&1 || true
echo "Credenciais e configuração (~/.claude e afins) removidas, se existiam."

echo
echo "== Removendo pacotes usados só pra gerar a ISO =="
echo "(squashfs-tools, genisoimage, syslinux-utils — não usados por outro script"
echo " desta coleção; reinstalar de novo é só rodar gerar-iso.sh outra vez)"
printf "Remover esses pacotes agora? (digite 'sim'): "
read -r CONF2
if [ "$CONF2" = "sim" ]; then
    apt-get remove -y squashfs-tools genisoimage syslinux-utils 2>/dev/null || true
    apt-get autoremove -y 2>/dev/null || true
    echo "Removidos."
else
    echo "Mantidos."
fi

echo
echo "== Concluído =="
