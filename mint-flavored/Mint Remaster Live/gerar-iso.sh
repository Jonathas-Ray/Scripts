#!/bin/bash
set -e

# ============================================
# gerar-iso.sh
# Roda no seu Ubuntu/Mint normal (com sudo), DEPOIS
# de você sair do chroot criado por preparar-build.sh
# (e de já ter rodado limpar-identidade.sh lá dentro).
#
# Desmonta os binds do chroot, reempacota o squashfs
# customizado, e remonta uma ISO nova reaproveitando
# os PARÂMETROS DE BOOT ORIGINAIS da ISO oficial (via
# 'xorriso -report_el_torito as_mkisofs') em vez de
# chutar offsets de BIOS/UEFI/Secure Boot na mão —
# é a técnica robusta padrão pra isso, porque esses
# detalhes mudam entre versões do Mint/Ubuntu.
# ============================================

BUILD_DIR="${BUILD_DIR:-$HOME/mint-remaster-build}"
CHROOT_DIR="$BUILD_DIR/chroot"

if [ "$(id -u)" -ne 0 ]; then
    echo "Rode com sudo: sudo $0"
    exit 1
fi

[ -f "$BUILD_DIR/.iso-original-path" ] || { echo "ERRO: rode preparar-build.sh primeiro."; exit 1; }
ISO_ORIGINAL="$(cat "$BUILD_DIR/.iso-original-path")"
MONTAGEM_ISO="$(cat "$BUILD_DIR/.iso-original-montagem")"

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

echo "== Passo 1/5: desmontando os binds do chroot (se ainda montados) =="
for M in dev/pts dev proc sys; do
    mountpoint -q "$CHROOT_DIR/$M" 2>/dev/null && umount -lf "$CHROOT_DIR/$M"
done
rm -f "$CHROOT_DIR/etc/resolv.conf"

echo
echo "== Passo 2/5: preparando a árvore da ISO nova =="
NOVA_ISO_DIR="$BUILD_DIR/iso-nova"
rm -rf "$NOVA_ISO_DIR"
mkdir -p "$NOVA_ISO_DIR"
spinner "Copiando arquivos da ISO original (exceto o squashfs antigo)..." \
    rsync -a --exclude='casper/filesystem.squashfs' "$MONTAGEM_ISO/" "$NOVA_ISO_DIR/"

SQUASHFS_REL="$(cd "$MONTAGEM_ISO" && find . -iname 'filesystem.squashfs' | head -n1 | sed 's|^\./||')"
[ -n "$SQUASHFS_REL" ] || { echo "ERRO: não encontrei o squashfs original de novo."; exit 1; }
SQUASHFS_NOVO="$NOVA_ISO_DIR/$SQUASHFS_REL"
mkdir -p "$(dirname "$SQUASHFS_NOVO")"

echo
echo "== Passo 3/5: gerando o squashfs customizado (compressão xz, igual ao original) =="
# "FATAL ERROR: xz uncompress failed with error code 9 (fragment block
# error)": NÃO é falta de memória (achei isso antes, estava errado — era
# tentativa e erro sem confirmar a causa real). É um bug conhecido e já
# corrigido do próprio squashfs-tools: "data race ao ler fragmentos na
# checagem de duplicados", presente na 4.7.5 (a versão desta máquina) e
# corrigido só na 4.7.6 (ainda não disponível via apt aqui). -no-duplicates
# desativa exatamente essa checagem com bug, sem precisar desistir de
# rodar em paralelo. Fonte: CHANGES.md do squashfs-tools (plougher/
# squashfs-tools no GitHub), entrada da versão 4.7.6.
#
# Continua deixando 1 núcleo de fora, pro sistema ficar responsivo
# enquanto a build roda.
NUCLEOS_TOTAL="$(nproc)"
NUCLEOS=$(( NUCLEOS_TOTAL - 1 ))
[ "$NUCLEOS" -lt 1 ] && NUCLEOS=1
# LC_ALL=C: força o "free" a sair em inglês (o awk abaixo depende do
# rótulo "Mem:" — em pt-BR sai "Mem.:", com ponto, e o awk não batia)
RAM_LIVRE_MB="$(LC_ALL=C free -m | awk '/^Mem:/{print $7}')"
PROCESSORS_POR_RAM=$(( RAM_LIVRE_MB / 1024 ))
[ "$PROCESSORS_POR_RAM" -lt 1 ] && PROCESSORS_POR_RAM=1
MKSQUASHFS_PROCESSORS="$NUCLEOS"
[ "$PROCESSORS_POR_RAM" -lt "$MKSQUASHFS_PROCESSORS" ] && MKSQUASHFS_PROCESSORS="$PROCESSORS_POR_RAM"
echo "CPU: $NUCLEOS_TOTAL núcleos (usando $NUCLEOS, 1 reservado) | RAM livre agora: ${RAM_LIVRE_MB}MB -> mksquashfs vai usar $MKSQUASHFS_PROCESSORS processador(es)"

rm -f "$SQUASHFS_NOVO"
spinner "mksquashfs..." mksquashfs "$CHROOT_DIR" "$SQUASHFS_NOVO" -comp xz -noappend -no-duplicates -processors "$MKSQUASHFS_PROCESSORS"

echo "Atualizando filesystem.size (usado pela barra de progresso do instalador)"
SIZE_FILE="$(dirname "$SQUASHFS_NOVO")/filesystem.size"
[ -f "$SIZE_FILE" ] && du -sx --block-size=1 "$CHROOT_DIR" | cut -f1 > "$SIZE_FILE"

echo
echo "== Passo 4/5: capturando parâmetros de boot originais (BIOS+UEFI) =="
OPTS_FILE="$BUILD_DIR/boot_opts.txt"
xorriso -indev "$ISO_ORIGINAL" -report_el_torito as_mkisofs > "$OPTS_FILE" 2>/dev/null || true
if ! grep -q '.' "$OPTS_FILE" 2>/dev/null; then
    echo "ERRO: não consegui extrair os parâmetros de boot da ISO original."
    echo "Não continue às cegas — investigue 'xorriso -indev \"$ISO_ORIGINAL\" -report_el_torito as_mkisofs' manualmente."
    exit 1
fi
echo "Parâmetros capturados em $OPTS_FILE:"
cat "$OPTS_FILE"

echo
echo "== Passo 5/5: gerando a ISO nova com xorriso =="
DESTINO="$HOME/mint-custom-$(date +%Y%m%d).iso"
# O arquivo capturado tem opções com aspas literais (ex:
# -V 'Linux Mint 22.3 Xfce 64-bit') — "$(cat)" sem aspas quebra isso no
# espaço de dentro das aspas (o shell só separa por espaço, não
# reinterpreta aquelas aspas). "-options_from_file" pareceria a solução
# óbvia, mas o "-as mkisofs" (emulação mkisofs) não reconhece essa opção.
# Solução: montar o comando como STRING e rodar com "eval" — eval faz o
# shell reprocessar a string inteira do zero, e aí as aspas do arquivo
# são interpretadas de verdade (agrupam o texto como 1 argumento só).
# O arquivo tem 1 opção por LINHA — "echo $(cat arquivo)" (sem aspas no
# meio) achata as quebras de linha em espaço; sem isso, "eval" trata cada
# linha como um comando separado e quebra tudo na segunda linha.
OPTS_ONELINE="$(echo $(cat "$OPTS_FILE"))"
CMD="xorriso -as mkisofs -volid MINTCUSTOM -output '$DESTINO' $OPTS_ONELINE '$NOVA_ISO_DIR'"
eval "$CMD"

echo
echo "== Checksum (guarde pra conferir integridade depois de gravar/copiar) =="
sha256sum "$DESTINO" | tee "$DESTINO.sha256.txt"

echo
echo "== Pronto: $DESTINO =="
echo "*** IMPORTANTE: teste o boot desta ISO (BIOS e UEFI, numa VM ou noutro"
echo "pendrive) antes de confiar nela como definitiva. Remaster manual de ISO"
echo "híbrida é a parte mais arriscada deste processo. ***"
echo
echo "Depois de conferir que está boa, rode 'limpar-apos-gerar-iso.sh'."
