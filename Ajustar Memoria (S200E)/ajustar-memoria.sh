#!/bin/sh
set -e

# ============================================
# ajustar-memoria.sh (ASUS VivoBook S200E, 2GB RAM)
# Roda direto na máquina já instalada (não em chroot), como root.
#
# Pré-requisito manual: partição de swap de 6GB já criada no HD via
# GParted/Calamares durante a formatação — isso não dá pra automatizar
# aqui, tem que escolher disco/partição visualmente. Ver
# "../Preparar SSD Interno/preparar-ssd.sh" (Modo 2) se quiser scriptar
# a criação da swap numa máquina já instalada.
#
# Duas peças:
#
# 1) vm.swappiness=0 — usa a RAM toda antes de tocar na swap.
#
# 2) earlyoom — reserva 10% de RAM e 10% de swap livres e mata sozinho o
#    processo que mais consome memória antes do sistema travar de vez
#    (thrashing). Nesta máquina o pacote já veio instalado sem o unit
#    systemd (earlyoom.service não existia em /lib/systemd/system nem em
#    /etc/systemd/system) — o script cria o unit manualmente se faltar.
# ============================================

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

echo "== Ajustando vm.swappiness=0 =="
echo "vm.swappiness=0" >> /etc/sysctl.conf
sysctl vm.swappiness=0

echo
echo "== Instalando earlyoom =="
spinner "Instalando earlyoom..." apt-get install -y earlyoom

echo
echo "== Configurando earlyoom (margem 10% RAM / 10% swap) =="
if [ -f /etc/default/earlyoom ]; then
    sed -i 's/^EARLYOOM_ARGS=.*/EARLYOOM_ARGS="-m 10 -s 10"/' /etc/default/earlyoom
fi

if [ ! -f /lib/systemd/system/earlyoom.service ] && [ ! -f /etc/systemd/system/earlyoom.service ]; then
    echo "Unit systemd do earlyoom não existe (caso já visto nesta máquina) — criando manualmente."
    cat > /etc/systemd/system/earlyoom.service <<'EOF'
[Unit]
Description=earlyoom - Early OOM Daemon

[Service]
ExecStart=/usr/bin/earlyoom -m 10 -s 10
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
fi

systemctl enable --now earlyoom

echo
echo "== Concluído =="
echo "Resultado esperado: RAM usada por completo antes de qualquer swap (swappiness=0),"
echo "com earlyoom garantindo que o sistema não trave de vez antes disso."
echo "Lembrete: a partição de swap de 6GB é criada manualmente no particionador, não por este script."
