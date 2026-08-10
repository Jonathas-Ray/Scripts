#!/bin/sh
set -e

# ============================================
# ajustar-memoria.sh (Linux Mint)
# Roda DENTRO do chroot (Passo 2, mesmo momento do
# configurar-firefox.sh / reduzir-servicos.sh).
#
# Objetivo: usar a RAM disponível INTEIRA antes de tocar
# na swap (por padrão), mas reservar uma margem pra o
# sistema operacional continuar respondendo mesmo se
# algum processo comer a RAM toda — sem isso, o normal é
# o sistema travar por completo (thrashing) antes do
# OOM-killer nativo do kernel agir, tarde demais pra você
# conseguir nem abrir um gerenciador de tarefas.
#
# Duas peças, mesmo raciocínio do
# preparar-ssd.sh/ajustar_swappiness:
#
# 1) vm.swappiness=1 — kernel evita swap até a RAM estar
#    quase esgotada (não usei 0 de propósito: em alguns
#    kernels isso pode acionar o OOM-killer no lugar de
#    usar a swap, que seria pior).
#
# 2) earlyoom — fica de olho na RAM+swap livre e MATA
#    sozinho o processo que mais está comendo memória
#    ANTES do sistema travar de vez. Os padrões do pacote
#    (10% de RAM livre, 10% de swap livre) já são a
#    "margem reservada" que o sistema mantém guardada.
#    zram-tools complementa: cria uma swap comprimida
#    DENTRO da RAM (mais rápida que disco), então mesmo
#    quando a swap for usada, o tranco é bem menor.
# ============================================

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

echo "== Ajustando vm.swappiness=1 =="
echo "vm.swappiness=1" > /etc/sysctl.d/99-swappiness.conf
echo "Aplicado em /etc/sysctl.d/99-swappiness.conf (entra em vigor no próximo boot de cada máquina real)."

echo
echo "== Instalando earlyoom (mata processo antes do sistema travar) =="
spinner "Instalando earlyoom..." apt-get install -y earlyoom
systemctl enable earlyoom
echo "earlyoom habilitado com os padrões do pacote (age com ~10% de RAM+swap livres)."
echo "Pra mudar a margem, edite /etc/default/earlyoom (EARLYOOM_ARGS) em cada máquina."

echo
echo "== Instalando zram-tools (swap comprimida em RAM, reduz o tranco quando a swap for usada) =="
spinner "Instalando zram-tools..." apt-get install -y zram-tools
systemctl enable zramswap

echo
echo "== Concluído =="
echo "Resultado esperado: RAM usada por completo antes de qualquer swap (swappiness=1),"
echo "com earlyoom garantindo que o sistema não trave de vez antes disso."
