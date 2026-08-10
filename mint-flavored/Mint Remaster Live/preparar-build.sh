#!/bin/bash
set -e

# ============================================
# preparar-build.sh
# Roda no seu Ubuntu/Mint normal (com sudo), SEM
# precisar dar boot em nada ao vivo. Baixa a ISO
# oficial do Mint (se não existir uma local), monta
# via loopback, extrai o squashfs pra uma pasta de
# trabalho e entra num chroot nela — dali em diante,
# tudo que você instalar/configurar fica só dentro
# dessa pasta, sem tocar no seu sistema real.
#
# Equivalente ao "remasterpup2 abre uma sessão live
# pra você configurar", só que aqui é um chroot numa
# ISO baixada, não a sua sessão de verdade.
# ============================================

MIRROR_PADRAO="https://mirrors.edge.kernel.org/linuxmint/stable"
VERSAO="${1:-22.3}"
EDICAO="${2:-xfce}"
ISO_NOME="linuxmint-${VERSAO}-${EDICAO}-64bit.iso"

BUILD_DIR="${BUILD_DIR:-$HOME/mint-remaster-build}"
ISO_DIR="$BUILD_DIR/iso-original"
MONTAGEM_ISO="$BUILD_DIR/mnt-iso"
CHROOT_DIR="$BUILD_DIR/chroot"

spinner() {
    msg="$1"; shift
    logfile="$(mktemp)"
    "$@" >"$logfile" 2>&1 &
    pid=$!
    sp='/-\|'; i=0; inicio=$(date +%s)
    while kill -0 "$pid" 2>/dev/null; do
        i=$(( (i + 1) % 4 ))
        frame=$(printf '%s' "$sp" | cut -c$((i + 1)))
        printf '\r%s %s (%ss)  ' "$msg" "$frame" "$(($(date +%s) - inicio))"
        sleep 0.2
    done
    if wait "$pid"; then status=0; else status=$?; fi
    if [ "$status" -eq 0 ]; then
        printf '\r%s OK (%ss)          \n' "$msg" "$(($(date +%s) - inicio))"
    else
        printf '\r%s FALHOU (%ss)          \n' "$msg" "$(($(date +%s) - inicio))"
    fi
    cat "$logfile"; rm -f "$logfile"
    return "$status"
}

if [ "$(id -u)" -ne 0 ]; then
    echo "Rode com sudo (precisa de loopback mount e chroot): sudo $0"
    exit 1
fi

echo "== Passo 1/4: dependências =="
FALTANDO=""
for BIN_PKG in unsquashfs:squashfs-tools mksquashfs:squashfs-tools xorriso:xorriso isohybrid:syslinux-utils; do
    BIN="${BIN_PKG%%:*}"; PKG="${BIN_PKG##*:}"
    command -v "$BIN" >/dev/null 2>&1 || { echo "$FALTANDO" | grep -qw "$PKG" || FALTANDO="$FALTANDO $PKG"; }
done
if [ -n "$FALTANDO" ]; then
    spinner "Instalando:$FALTANDO..." apt-get install -y $FALTANDO
fi

mkdir -p "$ISO_DIR" "$MONTAGEM_ISO" "$CHROOT_DIR"

ISO_PATH="$ISO_DIR/$ISO_NOME"
if [ -f "$ISO_PATH" ]; then
    echo "== ISO já presente: $ISO_PATH (não vou baixar de novo) =="
else
    echo "== Passo 2/4: baixando $ISO_NOME (alguns GB, pode demorar) =="
    curl -fL --progress-bar -o "$ISO_PATH" "$MIRROR_PADRAO/$VERSAO/$ISO_NOME"
fi

echo
echo "== Conferindo integridade (sha256sum oficial) =="
CHECKSUMS="$BUILD_DIR/sha256sum.txt"
curl -fsSL -o "$CHECKSUMS" "$MIRROR_PADRAO/$VERSAO/sha256sum.txt"
ESPERADO="$(grep -E "[ *]$ISO_NOME\$" "$CHECKSUMS" | awk '{print $1}')"
OBTIDO="$(sha256sum "$ISO_PATH" | awk '{print $1}')"
if [ -z "$ESPERADO" ] || [ "$ESPERADO" != "$OBTIDO" ]; then
    echo "ERRO: checksum não confere (ou não encontrado no sha256sum.txt)."
    echo "Esperado: $ESPERADO"
    echo "Obtido:   $OBTIDO"
    echo "NÃO continue com uma ISO que falhou a checagem de integridade."
    exit 1
fi
echo "Checksum OK."
echo "(isso confirma que o arquivo não corrompeu/foi adulterado no download;"
echo " se quiser confirmar também a AUTENTICIDADE via GPG, siga"
echo " https://linuxmint.com/verify.php manualmente antes de prosseguir)"

echo
echo "== Passo 3/4: montando a ISO e extraindo o squashfs =="
mountpoint -q "$MONTAGEM_ISO" && umount "$MONTAGEM_ISO"
mount -o loop,ro "$ISO_PATH" "$MONTAGEM_ISO"

SQUASHFS_PATH="$(find "$MONTAGEM_ISO" -iname 'filesystem.squashfs' | head -n1)"
if [ -z "$SQUASHFS_PATH" ]; then
    echo "ERRO: não encontrei filesystem.squashfs dentro da ISO."
    umount "$MONTAGEM_ISO"
    exit 1
fi

if [ -d "$CHROOT_DIR/etc" ]; then
    echo "Pasta de chroot já existe ($CHROOT_DIR) — pulando extração (apague-a antes se quiser recomeçar do zero)."
else
    spinner "Extraindo squashfs..." unsquashfs -f -d "$CHROOT_DIR" "$SQUASHFS_PATH"
fi

echo "== Guardando de onde veio a ISO original (pro passo de gerar-iso.sh) =="
echo "$ISO_PATH" > "$BUILD_DIR/.iso-original-path"
echo "$MONTAGEM_ISO" > "$BUILD_DIR/.iso-original-montagem"

echo
echo "== Passo 4/4: preparando e entrando no chroot =="
mount --bind /dev "$CHROOT_DIR/dev"
mount --bind /proc "$CHROOT_DIR/proc"
mount --bind /sys "$CHROOT_DIR/sys"
mount --bind /dev/pts "$CHROOT_DIR/dev/pts" 2>/dev/null || true
cp /etc/resolv.conf "$CHROOT_DIR/etc/resolv.conf"

echo
echo "Você está prestes a entrar no chroot em: $CHROOT_DIR"
echo "Dentro dele, rode o que quiser que fique gravado na ISO:"
echo "  - Backup no GDrive via Linux: ./setup.sh --preparar"
echo "  - Firefox Adblock e Sandbox (Mint): ./configurar-firefox.sh"
echo "NÃO rode 'Em caso de desespero.sh' (Claude Code) aqui dentro."
echo "Quando terminar, digite 'exit' pra sair do chroot e volte aqui pra rodar"
echo "'limpar-identidade.sh' e depois 'gerar-iso.sh'."
echo
printf "Pressione ENTER para entrar no chroot: "
read -r _

chroot "$CHROOT_DIR" /bin/bash
