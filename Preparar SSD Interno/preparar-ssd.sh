#!/bin/sh
set -e

# ============================================
# preparar-ssd.sh
# Genérico: roda tanto de um Live USB (Puppy ou
# qualquer Linux com parted/mkfs) quanto DEPOIS de
# uma instalação normal já feita direto no PC (ex:
# outra máquina, com pouca RAM, sem ser Live USB).
#
# Dois modos:
#   1) COMPLETO  — apaga um disco interno inteiro e
#      cria SWAP + partição RESERVA (ext4, pra uma
#      futura instalação) + DADOS (resto, ext4).
#      Pensado pro SSD "companheiro" do Live USB.
#   2) SÓ SWAP   — não mexe nas partições existentes.
#      Usa espaço livre do disco se houver; senão
#      cria um ARQUIVO de swap dentro de uma
#      partição ext4 já existente. Pensado pra uma
#      máquina que já tem um SO instalado (ex: PC de
#      2GB de RAM instalado direto, sem Live USB).
#
# Nos dois modos, ao final ajusta vm.swappiness pra
# 1 (mínimo prático) — o kernel só recorre à swap
# quando a RAM estiver quase esgotada.
# ============================================

SWAP_LABEL="SWAP"
RESERVA_LABEL="RESERVA"
DADOS_LABEL="DADOS"

ajustar_swappiness() {
    echo
    echo "== Ajustando vm.swappiness (última etapa) =="
    echo "vm.swappiness=1" > /etc/sysctl.d/99-swappiness.conf
    sysctl -w vm.swappiness=1 >/dev/null 2>&1 || true
    echo "vm.swappiness=1 aplicado agora e salvo em /etc/sysctl.d/99-swappiness.conf."
    echo "Com isso o kernel evita usar a swap até a RAM estar praticamente esgotada"
    echo "(swappiness=0 foi evitado de propósito: em alguns kernels isso pode acionar"
    echo "o OOM-killer em vez de usar a swap, o que seria pior numa máquina fraca)."
}

pedir_tamanho_swap() {
    echo
    free -h 2>/dev/null | grep -E "Mem|total" || true
    printf "Tamanho da SWAP em GB (padrão 12): "
    read -r RESP
    SWAP_GIB="${RESP:-12}"
}

echo "== Discos internos candidatos (USB/removível excluído) =="
CANDIDATOS="$(lsblk -dn -o NAME,TRAN,RM,TYPE | awk '$4=="disk" && $2!="usb" && $3!="1" {print $1}')"

if [ -z "$CANDIDATOS" ]; then
    echo "ERRO: nenhum disco interno (não-USB) encontrado."
    exit 1
fi

for D in $CANDIDATOS; do
    lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT "/dev/$D"
    echo
done

printf "Digite o NOME EXATO do disco (ex: sda): "
read -r DISCO
DEVICE="/dev/$DISCO"

if [ ! -b "$DEVICE" ]; then
    echo "ERRO: $DEVICE não existe."
    exit 1
fi

echo "$CANDIDATOS" | grep -qxF "$DISCO" || {
    echo "ERRO: '$DISCO' não está na lista de discos internos acima. Abortando por segurança."
    exit 1
}

echo
echo "Modos disponíveis:"
echo "  1) COMPLETO — apaga o disco inteiro, cria SWAP + RESERVA(20GB) + DADOS(resto)"
echo "  2) SÓ SWAP  — não mexe no que já existe; só adiciona uma swap (partição ou arquivo)"
printf "Escolha (1 ou 2): "
read -r MODO

case "$MODO" in
    1) ;;
    2) ;;
    *) echo "Opção inválida."; exit 1 ;;
esac

for pkg_check in parted mkswap; do
    command -v "$pkg_check" >/dev/null 2>&1 || { echo "ERRO: '$pkg_check' não encontrado."; exit 1; }
done

# ============================================
# MODO 1: COMPLETO (apaga o disco inteiro)
# ============================================
if [ "$MODO" = "1" ]; then
    RESERVA_GIB=20
    pedir_tamanho_swap

    TAM_BYTES="$(lsblk -bdn -o SIZE "$DEVICE")"
    TAM_MIN_BYTES=$(( (SWAP_GIB + RESERVA_GIB + 1) * 1024 * 1024 * 1024 ))
    if [ "$TAM_BYTES" -lt "$TAM_MIN_BYTES" ]; then
        echo "ERRO: $DEVICE é pequeno demais pra swap de ${SWAP_GIB}GB + reserva de ${RESERVA_GIB}GB."
        exit 1
    fi

    command -v mkfs.ext4 >/dev/null 2>&1 || { echo "ERRO: 'mkfs.ext4' não encontrado."; exit 1; }

    echo
    echo "############################################################"
    echo "# ATENÇÃO: isso vai APAGAR TUDO em $DEVICE, sem volta.       #"
    echo "############################################################"
    lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT "$DEVICE"
    echo
    printf "Pra confirmar, digite o nome do disco de novo (%s): " "$DISCO"
    read -r CONFIRMA
    if [ "$CONFIRMA" != "$DISCO" ]; then
        echo "Não bateu. Abortado, nada foi apagado."
        exit 1
    fi

    echo
    echo "== Desmontando quaisquer partições montadas de $DEVICE =="
    for P in $(lsblk -ln -o NAME "$DEVICE" | tail -n +2); do
        umount "/dev/$P" 2>/dev/null || true
        swapoff "/dev/$P" 2>/dev/null || true
    done

    echo "== Limpando tabela de partições antiga =="
    wipefs -a "$DEVICE"

    echo "== Criando tabela GPT e as 3 partições =="
    SWAP_END=$((1 + SWAP_GIB * 1024))
    RESERVA_END=$((SWAP_END + RESERVA_GIB * 1024))

    parted -s "$DEVICE" mklabel gpt
    parted -s "$DEVICE" mkpart swap linux-swap 1MiB "${SWAP_END}MiB"
    parted -s "$DEVICE" mkpart reserva ext4 "${SWAP_END}MiB" "${RESERVA_END}MiB"
    parted -s "$DEVICE" mkpart dados ext4 "${RESERVA_END}MiB" 100%

    partprobe "$DEVICE" 2>/dev/null || blockdev --rereadpt "$DEVICE" 2>/dev/null || true
    sleep 2

    PART_SWAP="${DEVICE}1"; PART_RESERVA="${DEVICE}2"; PART_DADOS="${DEVICE}3"
    [ -b "${DEVICE}p1" ] && { PART_SWAP="${DEVICE}p1"; PART_RESERVA="${DEVICE}p2"; PART_DADOS="${DEVICE}p3"; }

    for P in "$PART_SWAP" "$PART_RESERVA" "$PART_DADOS"; do
        i=0
        while [ ! -b "$P" ] && [ "$i" -lt 10 ]; do sleep 1; i=$((i + 1)); done
        [ -b "$P" ] || { echo "ERRO: não encontrei $P depois de particionar."; exit 1; }
    done

    echo "== Formatando =="
    mkswap -L "$SWAP_LABEL" "$PART_SWAP"
    mkfs.ext4 -F -L "$RESERVA_LABEL" "$PART_RESERVA"
    mkfs.ext4 -F -L "$DADOS_LABEL" "$PART_DADOS"

    echo "== Ativando swap agora =="
    swapon "$PART_SWAP"

    UUID_SWAP="$(blkid -s UUID -o value "$PART_SWAP")"
    if [ -n "$UUID_SWAP" ] && ! grep -q "$UUID_SWAP" /etc/fstab 2>/dev/null; then
        echo "UUID=$UUID_SWAP  none  swap  sw  0  0" >> /etc/fstab
        echo "Entrada adicionada em /etc/fstab pra ativar a swap sozinha nos próximos boots."
    fi

    ajustar_swappiness

    echo
    echo "== Concluído =="
    echo "$PART_SWAP     -> swap (${SWAP_GIB}GB)"
    echo "$PART_RESERVA  -> ext4 (${RESERVA_GIB}GB, reservada pra futura instalação)"
    echo "$PART_DADOS    -> ext4 (resto do disco, uso geral)"
    exit 0
fi

# ============================================
# MODO 2: SÓ SWAP (não mexe no que já existe)
# ============================================
pedir_tamanho_swap
SWAP_MIB=$((SWAP_GIB * 1024))

echo
echo "== Discos/partições em $DEVICE =="
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT "$DEVICE"
echo
printf "Confirma usar $DEVICE pra criar a swap de ${SWAP_GIB}GB? (digite 'sim'): "
read -r CONFIRMA
[ "$CONFIRMA" = "sim" ] || { echo "Abortado."; exit 1; }

echo
echo "== Procurando espaço livre não particionado em $DEVICE =="
FREE_START_MIB="$(parted -s "$DEVICE" unit MiB print free 2>/dev/null | grep "Free Space" | awk -v need="$SWAP_MIB" '{ s=$1+0; e=$2+0; if ((e-s) >= need) print s }' | tail -n1)"

if [ -n "$FREE_START_MIB" ]; then
    echo "Espaço livre suficiente encontrado — vou criar uma PARTIÇÃO de swap nova."
    END_MIB=$((FREE_START_MIB + SWAP_MIB))
    NUM=$(($(lsblk -ln -o NAME "$DEVICE" | grep -cE "^${DISCO}[0-9]+$") + 1))
    NOVA_PART="${DEVICE}${NUM}"
    [ -b "${DEVICE}p1" ] && NOVA_PART="${DEVICE}p${NUM}"

    parted -s "$DEVICE" mkpart swap linux-swap "${FREE_START_MIB}MiB" "${END_MIB}MiB"
    partprobe "$DEVICE" 2>/dev/null || blockdev --rereadpt "$DEVICE" 2>/dev/null || true

    i=0
    while [ ! -b "$NOVA_PART" ] && [ "$i" -lt 10 ]; do sleep 1; i=$((i + 1)); done
    [ -b "$NOVA_PART" ] || { echo "ERRO: não encontrei $NOVA_PART depois de particionar."; exit 1; }

    mkswap -L "$SWAP_LABEL" "$NOVA_PART"
    swapon "$NOVA_PART"

    UUID_SWAP="$(blkid -s UUID -o value "$NOVA_PART")"
    if [ -n "$UUID_SWAP" ] && ! grep -q "$UUID_SWAP" /etc/fstab 2>/dev/null; then
        echo "UUID=$UUID_SWAP  none  swap  sw  0  0" >> /etc/fstab
    fi

    ajustar_swappiness
    echo
    echo "== Concluído: $NOVA_PART criada como swap de ${SWAP_GIB}GB =="
    exit 0
fi

echo "Não há espaço livre suficiente pra uma partição nova."
echo "== Vou criar um ARQUIVO de swap dentro de uma partição ext4 já existente =="
echo
echo "Partições ext* montadas em $DEVICE:"
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT "$DEVICE" | grep -E "ext[234]" || true
echo
printf "Digite o ponto de montagem onde criar o arquivo de swap (ex: /): "
read -r MONTAGEM

if [ ! -d "$MONTAGEM" ]; then
    echo "ERRO: '$MONTAGEM' não é um diretório válido/montado."
    exit 1
fi

FSTYPE_ALVO="$(findmnt -no FSTYPE --target "$MONTAGEM" 2>/dev/null || true)"
case "$FSTYPE_ALVO" in
    ext2|ext3|ext4|xfs|btrfs) ;;
    *) echo "ERRO: sistema de arquivos '$FSTYPE_ALVO' em '$MONTAGEM' não é recomendado pra arquivo de swap."; exit 1 ;;
esac

LIVRE_MB="$(df -Pm "$MONTAGEM" | tail -1 | awk '{print $4}')"
if [ "$LIVRE_MB" -lt "$SWAP_MIB" ]; then
    echo "ERRO: só há ${LIVRE_MB}MB livres em $MONTAGEM, precisa de ${SWAP_MIB}MB."
    exit 1
fi

SWAPFILE="${MONTAGEM%/}/swapfile"
echo "== Criando $SWAPFILE (${SWAP_GIB}GB) =="
fallocate -l "${SWAP_GIB}G" "$SWAPFILE" 2>/dev/null || dd if=/dev/zero of="$SWAPFILE" bs=1M count="$SWAP_MIB" status=progress
chmod 600 "$SWAPFILE"
mkswap "$SWAPFILE"
swapon "$SWAPFILE"

if ! grep -q "$SWAPFILE" /etc/fstab 2>/dev/null; then
    echo "$SWAPFILE  none  swap  sw  0  0" >> /etc/fstab
fi

ajustar_swappiness
echo
echo "== Concluído: $SWAPFILE criado e ativado como swap de ${SWAP_GIB}GB =="
