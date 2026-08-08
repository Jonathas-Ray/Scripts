#!/bin/sh
set -e

# ============================================
# criar-persistencia.sh
# Roda DENTRO do Puppy (FossaPup64), já booted a
# partir do pendrive. Ativa persistência nativa
# (PUPMODE=13) sem precisar do assistente gráfico
# "Menu > Setup > Save Session".
#
# Lógica (idempotente):
# 1. Procura, em qualquer disco, uma partição já
#    rotulada "SETUBAL". Se achar, reaproveita —
#    não mexe em partições, só garante a pasta
#    "fossapup64save" dentro dela.
# 2. Se não achar nenhuma, detecta sozinho qual
#    disco tem a mídia do Puppy (a partição
#    iso9660 do boot) e cria uma partição ext4
#    NOVA logo depois dela, no mesmo disco (um
#    bloco único, sem mexer nas partições
#    existentes), já rotulada "SETUBAL".
#
# Baseado no código-fonte do woof-CE (init do
# initrd, função find_save_file): ele procura por
# "${DISTRO_FILE_PREFIX}save" (= "fossapup64save"
# no FossaPup64) na raiz de qualquer partição
# ext2/3/4 e usa a partição inteira como camada
# persistente se for uma PASTA (em vez de um
# arquivo .2fs/.3fs/.4fs).
# ============================================

SAVE_LABEL="SETUBAL"
SAVE_FOLDER_NAME="fossapup64save"
MNT="/mnt/puppysave-setup"

usar_particao() {
    part="$1"
    mkdir -p "$MNT"
    mount "$part" "$MNT"
    if [ -d "$MNT/$SAVE_FOLDER_NAME" ]; then
        echo "Pasta '$SAVE_FOLDER_NAME' já existe em $part. Nada a fazer."
    else
        mkdir -p "$MNT/$SAVE_FOLDER_NAME"
        echo "Pasta '$SAVE_FOLDER_NAME' criada em $part."
    fi
    umount "$MNT"
    rmdir "$MNT"
    echo
    echo "== Persistência pronta em ${part}:/${SAVE_FOLDER_NAME} =="
    echo "Reinicie e dê boot de novo neste pendrive pra ativar (se ainda não estava ativa)."
}

echo "== Procurando partição de persistência já existente (label $SAVE_LABEL) =="
EXISTING_PART="$(blkid -L "$SAVE_LABEL" 2>/dev/null || true)"

if [ -n "$EXISTING_PART" ]; then
    echo "Encontrada: $EXISTING_PART — reaproveitando, sem criar partição nova."
    usar_particao "$EXISTING_PART"
    exit 0
fi

echo "Nenhuma partição '$SAVE_LABEL' encontrada. Vou criar uma nova."
echo
echo "== Detectando automaticamente o disco onde a ISO do Puppy foi gravada =="
command -v blkid >/dev/null 2>&1 || { echo "ERRO: 'blkid' não encontrado."; exit 1; }

ISO_PART="$(blkid -t TYPE=iso9660 -o device 2>/dev/null | head -n1)"
if [ -z "$ISO_PART" ]; then
    echo "ERRO: não encontrei nenhuma partição iso9660 (mídia de boot do Puppy)."
    echo "Rode 'lsblk' e 'blkid' manualmente e investigue antes de continuar."
    exit 1
fi

DISCO="$(lsblk -no pkname "$ISO_PART" 2>/dev/null | head -n1)"
if [ -z "$DISCO" ]; then
    echo "ERRO: não consegui identificar o disco por trás de $ISO_PART."
    exit 1
fi
DEVICE="/dev/$DISCO"

echo "Partição da ISO: $ISO_PART  →  Disco: $DEVICE"
echo
echo "== Discos disponíveis (conferência) =="
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT
echo
echo "Detalhe de $DEVICE:"
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL "$DEVICE"
echo
echo "Isso vai CRIAR uma partição NOVA no espaço livre de $DEVICE,"
echo "logo depois da mídia do Puppy (as partições existentes não são tocadas)."
printf "Confirma? (digite 'sim' para continuar): "
read -r CONFIRMA
if [ "$CONFIRMA" != "sim" ]; then
    echo "Abortado."
    exit 1
fi

command -v parted >/dev/null 2>&1 || { echo "ERRO: 'parted' não encontrado neste sistema."; exit 1; }
command -v mkfs.ext4 >/dev/null 2>&1 || { echo "ERRO: 'mkfs.ext4' não encontrado neste sistema."; exit 1; }

echo
echo "== Localizando espaço livre em $DEVICE =="
FREE_LINE="$(parted -s "$DEVICE" unit MB print free | grep "Free Space" | tail -n 1)"
if [ -z "$FREE_LINE" ]; then
    echo "ERRO: não encontrei espaço livre em $DEVICE."
    exit 1
fi
START="$(echo "$FREE_LINE" | awk '{print $1}')"
END="$(echo "$FREE_LINE" | awk '{print $2}')"
echo "Espaço livre encontrado: $START até $END"

NUM=$(($(lsblk -ln -o NAME "$DEVICE" | grep -cE "^${DISCO}[0-9]+$") + 1))
NOVA_PART_DEV="/dev/${DISCO}${NUM}"

echo
echo "== Criando partição ext4 ($NOVA_PART_DEV) de $START até $END =="
parted -s "$DEVICE" mkpart primary ext4 "$START" "$END"
partprobe "$DEVICE" 2>/dev/null || blockdev --rereadpt "$DEVICE" 2>/dev/null || true

i=0
while [ ! -b "$NOVA_PART_DEV" ] && [ "$i" -lt 10 ]; do
    sleep 1
    i=$((i + 1))
done

if [ ! -b "$NOVA_PART_DEV" ]; then
    echo "ERRO: não encontrei $NOVA_PART_DEV depois de criar a partição."
    echo "Rode 'lsblk' e confira manualmente."
    exit 1
fi

echo "== Formatando $NOVA_PART_DEV como ext4 (label $SAVE_LABEL) =="
mkfs.ext4 -F -L "$SAVE_LABEL" "$NOVA_PART_DEV"

usar_particao "$NOVA_PART_DEV"
