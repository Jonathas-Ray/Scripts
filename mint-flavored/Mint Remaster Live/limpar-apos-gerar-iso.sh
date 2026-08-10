#!/bin/sh
set -e

# ============================================
# limpar-apos-gerar-iso.sh
# Roda DEPOIS de gerar-iso.sh, e depois de você já
# ter conferido que a ISO gerada está boa (testada,
# ou copiada em lugar seguro).
#
# Apaga a pasta de build (~/mint-remaster-build, pode
# ter uns 10-15GB: ISO original + chroot extraído +
# árvore da ISO nova) e os pacotes usados só pra
# gerar a ISO. NÃO mexe na ISO final.
# ============================================

BUILD_DIR="${BUILD_DIR:-$HOME/mint-remaster-build}"

echo "== Conferindo que não sobrou nada montado do chroot =="
CHROOT_DIR="$BUILD_DIR/chroot"
for M in dev/pts dev proc sys; do
    mountpoint -q "$CHROOT_DIR/$M" 2>/dev/null && { echo "Desmontando $CHROOT_DIR/$M"; umount -lf "$CHROOT_DIR/$M"; }
done
if [ -f "$BUILD_DIR/.iso-original-montagem" ]; then
    MONTAGEM_ISO="$(cat "$BUILD_DIR/.iso-original-montagem")"
    mountpoint -q "$MONTAGEM_ISO" 2>/dev/null && { echo "Desmontando $MONTAGEM_ISO"; umount "$MONTAGEM_ISO"; }
fi

echo
if [ -d "$BUILD_DIR" ]; then
    du -sh "$BUILD_DIR" 2>/dev/null || true
    printf "Apagar %s inteira (ISO original + chroot + árvore de build)? (digite 'sim'): " "$BUILD_DIR"
    read -r CONF
    if [ "$CONF" = "sim" ]; then
        rm -rf "$BUILD_DIR"
        echo "Removida."
    else
        echo "Mantida (você disse não)."
    fi
else
    echo "Não encontrei $BUILD_DIR. Talvez já tenha sido removida."
fi

echo
echo "== Removendo pacotes usados só pra gerar a ISO =="
echo "(xorriso, squashfs-tools, syslinux-utils — não usados por outro script"
echo " desta coleção; reinstalar de novo é só rodar preparar-build.sh outra vez)"
printf "Remover esses pacotes agora? (digite 'sim'): "
read -r CONF2
if [ "$CONF2" = "sim" ]; then
    apt-get remove -y xorriso squashfs-tools syslinux-utils 2>/dev/null || true
    apt-get autoremove -y 2>/dev/null || true
    echo "Removidos."
else
    echo "Mantidos."
fi

echo
echo "== Concluído =="
