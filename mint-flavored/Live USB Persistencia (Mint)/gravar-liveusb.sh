#!/bin/sh
set -e

# ============================================
# gravar-liveusb.sh (Linux Mint)
# Roda no seu Ubuntu/Mint normal, com sudo. Pega uma
# ISO customizada JÁ TESTADA (gerada por
# "Mint Remaster Live/gerar-iso.sh") e:
#   1) Patcheia boot/grub/grub.cfg e isolinux/live.cfg
#      pra já bootar com "persistent" por padrão (sem
#      precisar digitar a flag ou editar o menu de boot
#      toda vez).
#   2) Grava a ISO patcheada no pendrive via dd.
#   3) Cria uma partição ext4 rotulada "casper-rw" no
#      espaço livre que sobrar — é o equivalente do
#      Ubuntu/Casper pro "fossapup64save" do Puppy: o
#      Casper (initramfs do live boot) procura por uma
#      partição/arquivo chamado casper-rw quando recebe
#      o parâmetro de boot "persistent".
#
# Por que patchear ANTES do dd, e não editar o pendrive
# já gravado: boot/grub/grub.cfg e isolinux/live.cfg
# ficam DENTRO da própria imagem ISO9660. Depois do dd,
# essa partição é somente-leitura (iso9660 não é
# regravável) — não dá pra editar o arquivo no pendrive
# depois. A saída é reempacotar a ISO com
# 'xorriso -boot_image any replay' (troca só os 2
# arquivos, sem precisar re-extrair squashfs nem
# recompactar nada) e só então gravar a versão já
# corrigida.
#
# *** NÃO TESTADO PONTA A PONTA (boot real do pendrive
# resultante) *** — os caminhos boot/grub/grub.cfg e
# isolinux/live.cfg foram conferidos na ISO oficial real
# (linuxmint-22.3-xfce-64bit.iso), mas o patch+dd+boot
# completo ainda não foi validado numa máquina real.
# Teste o boot (BIOS e UEFI) antes de confiar nisso como
# definitivo — mesma cautela do gerar-iso.sh.
# ============================================

GRUB_CFG_REL="boot/grub/grub.cfg"
LIVE_CFG_REL="isolinux/live.cfg"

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

if [ "$(id -u)" -ne 0 ]; then
    echo "Rode com sudo (precisa de loopback mount, parted e escrita direta no disco): sudo $0 [caminho-da-iso]"
    exit 1
fi

ISO_ORIGINAL="${1:-}"
if [ -z "$ISO_ORIGINAL" ]; then
    printf "Caminho completo da ISO customizada já testada (ex: /home/usuario/mint-custom-20260810.iso): "
    read -r ISO_ORIGINAL
fi
[ -f "$ISO_ORIGINAL" ] || { echo "ERRO: '$ISO_ORIGINAL' não existe."; exit 1; }

echo "== Verificando dependências =="
FALTANDO=""
for BIN_PKG in xorriso:xorriso parted:parted mkfs.ext4:e2fsprogs; do
    BIN="${BIN_PKG%%:*}"; PKG="${BIN_PKG##*:}"
    command -v "$BIN" >/dev/null 2>&1 || { echo "$FALTANDO" | grep -qw "$PKG" || FALTANDO="$FALTANDO $PKG"; }
done
if [ -n "$FALTANDO" ]; then
    spinner "Instalando:$FALTANDO..." apt-get install -y $FALTANDO
fi

WORKDIR="$(mktemp -d)"
MONTAGEM="$WORKDIR/mnt"
mkdir -p "$MONTAGEM"

cleanup() {
    mountpoint -q "$MONTAGEM" 2>/dev/null && umount "$MONTAGEM" 2>/dev/null
    rm -rf "$WORKDIR"
}
trap cleanup EXIT

echo
echo "== Passo 1/4: extraindo grub.cfg e live.cfg da ISO original =="
mount -o loop,ro "$ISO_ORIGINAL" "$MONTAGEM"
[ -f "$MONTAGEM/$GRUB_CFG_REL" ] || { echo "ERRO: não encontrei $GRUB_CFG_REL na ISO. Layout diferente do esperado — confira manualmente."; exit 1; }
[ -f "$MONTAGEM/$LIVE_CFG_REL" ] || { echo "ERRO: não encontrei $LIVE_CFG_REL na ISO. Layout diferente do esperado — confira manualmente."; exit 1; }
cp "$MONTAGEM/$GRUB_CFG_REL" "$WORKDIR/grub.cfg"
cp "$MONTAGEM/$LIVE_CFG_REL" "$WORKDIR/live.cfg"
umount "$MONTAGEM"

echo
echo "== Passo 2/4: inserindo 'persistent' nas entradas de boot (todas — normal, compatibility mode, OEM) =="
sed -i 's/boot=casper /boot=casper persistent /' "$WORKDIR/grub.cfg" "$WORKDIR/live.cfg"
grep -q ' persistent ' "$WORKDIR/grub.cfg" || { echo "ERRO: não consegui inserir 'persistent' em grub.cfg — formato mudou, confira manualmente."; exit 1; }
grep -q ' persistent ' "$WORKDIR/live.cfg" || { echo "ERRO: não consegui inserir 'persistent' em live.cfg — formato mudou, confira manualmente."; exit 1; }
echo "OK — conferido nos dois arquivos."

echo
echo "== Passo 3/4: reempacotando a ISO (xorriso -boot_image any replay — só troca os 2 arquivos) =="
ISO_PERSISTENTE="$WORKDIR/persistente.iso"
xorriso -indev "$ISO_ORIGINAL" \
        -outdev "$ISO_PERSISTENTE" \
        -boot_image any replay \
        -map "$WORKDIR/grub.cfg" "/$GRUB_CFG_REL" \
        -map "$WORKDIR/live.cfg" "/$LIVE_CFG_REL" \
        -commit
[ -f "$ISO_PERSISTENTE" ] || { echo "ERRO: xorriso não gerou $ISO_PERSISTENTE."; exit 1; }
echo "ISO patcheada: $ISO_PERSISTENTE ($(du -h "$ISO_PERSISTENTE" | cut -f1))"

echo
echo "== Passo 4/4: escolher o pendrive de destino =="
echo "(só discos REMOVÍVEIS aparecem aqui — internos ficam de fora de propósito,"
echo " lógica invertida do preparar-ssd.sh, que só aceita internos)"
CANDIDATOS="$(lsblk -dn -o NAME,TRAN,RM,TYPE | awk '$4=="disk" && ($2=="usb" || $3=="1") {print $1}')"

if [ -z "$CANDIDATOS" ]; then
    echo "ERRO: nenhum disco removível encontrado. Conecte o pendrive e rode de novo."
    exit 1
fi

for D in $CANDIDATOS; do
    lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT "/dev/$D"
    echo
done

printf "Digite o NOME EXATO do pendrive (ex: sdb): "
read -r DISCO
DEVICE="/dev/$DISCO"

if [ ! -b "$DEVICE" ]; then
    echo "ERRO: $DEVICE não existe."
    exit 1
fi

echo "$CANDIDATOS" | grep -qxF "$DISCO" || {
    echo "ERRO: '$DISCO' não está na lista de discos removíveis acima. Abortando por segurança."
    exit 1
}

echo
echo "############################################################"
echo "# ATENÇÃO: isso vai APAGAR TUDO em $DEVICE, sem volta.       #"
echo "############################################################"
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT "$DEVICE"
echo
printf "Pra confirmar, digite o nome do disco de novo (%s): " "$DISCO"
read -r CONFIRMA
if [ "$CONFIRMA" != "$DISCO" ]; then
    echo "Não bateu. Abortado, nada foi gravado."
    exit 1
fi

echo
echo "== Desmontando quaisquer partições montadas de $DEVICE =="
for P in $(lsblk -ln -o NAME "$DEVICE" | tail -n +2); do
    umount "/dev/$P" 2>/dev/null || true
done

echo
echo "== Gravando a ISO no pendrive (dd — mostra progresso nativo, sem spinner) =="
dd if="$ISO_PERSISTENTE" of="$DEVICE" bs=4M conv=fsync status=progress
sync

echo
echo "== Criando partição ext4 'casper-rw' no espaço livre restante =="
partprobe "$DEVICE" 2>/dev/null || blockdev --rereadpt "$DEVICE" 2>/dev/null || true
sleep 2

FREE_LINE="$(parted -s "$DEVICE" unit MB print free | grep "Free Space" | tail -n 1)"
if [ -z "$FREE_LINE" ]; then
    echo "AVISO: não sobrou espaço livre em $DEVICE — pendrive pequeno demais pra ISO + persistência."
    echo "A ISO foi gravada e É bootável, só não vai ter persistência (sem casper-rw)."
    exit 0
fi
START="$(echo "$FREE_LINE" | awk '{print $1}')"
END="$(echo "$FREE_LINE" | awk '{print $2}')"

NUM=$(($(lsblk -ln -o NAME "$DEVICE" | grep -cE "^${DISCO}[0-9]+$") + 1))
NOVA_PART="${DEVICE}${NUM}"
[ -b "${DEVICE}p1" ] && NOVA_PART="${DEVICE}p${NUM}"

echo "Espaço livre: $START até $END -> criando $NOVA_PART"
parted -s "$DEVICE" mkpart primary ext4 "$START" "$END"
partprobe "$DEVICE" 2>/dev/null || blockdev --rereadpt "$DEVICE" 2>/dev/null || true

i=0
while [ ! -b "$NOVA_PART" ] && [ "$i" -lt 10 ]; do sleep 1; i=$((i + 1)); done
[ -b "$NOVA_PART" ] || { echo "ERRO: não encontrei $NOVA_PART depois de particionar."; exit 1; }

mkfs.ext4 -F -L casper-rw "$NOVA_PART"

echo
echo "== Concluído =="
echo "$DEVICE gravado com a ISO persistente + partição $NOVA_PART (casper-rw)."
echo
echo "*** IMPORTANTE: teste o boot deste pendrive (BIOS e UEFI) antes de confiar"
echo "nele — o patch de grub.cfg/live.cfg não foi validado ponta a ponta ainda. ***"
