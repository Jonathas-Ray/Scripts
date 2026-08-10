#!/usr/bin/env bash
set -e

# ============================================
# setup.sh (Puppy Linux / FossaPup64)
# Roda UMA VEZ por máquina. Puppy não tem systemd
# nem keyring gráfico rodando por padrão, então este
# setup também prepara uma sessão D-Bus + GNOME
# Keyring "headless" (senha vazia, só de uso local
# desta máquina) e usa ~/Startup em vez de systemd
# pra subir o serviço sozinho no boot.
#
# FossaPup64 é compilado a partir de binários do
# Ubuntu Focal e tem apt/dpkg funcionando; se por
# algum motivo o apt não resolver, cai pro "pkg"
# (Puppy Package Manager) como alternativa.
#
# Flag --preparar: instala dependências e deixa os
# scripts prontos em ~/ e ~/Startup/, mas SEM fazer
# o login do Google Drive nem tocar no Keyring, e
# SEM autodestruir esta pasta. Use isso quando o
# objetivo é preparar uma sessão live que vai virar
# uma ISO (Puppy Remaster Limpo/gerar-iso.sh) — o
# login de verdade não pode ir dentro da ISO, senão
# toda máquina que der boot nela usaria SUA conta.
# Depois, em cada máquina real, rode este mesmo
# script SEM a flag pra completar o login.
# ============================================

MODO_PREPARAR="no"
[ "$1" = "--preparar" ] && MODO_PREPARAR="yes"

REMOTE_NAME="gdrive-backup"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STARTUP_DIR="$HOME/Startup"

instalar_pkg() {
    apt-get install -y "$@" 2>/dev/null || pkg install -y "$@"
}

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

echo "== Verificando dependências =="
declare -A BIN_FOR_PKG=(
    [rclone]=rclone
    [inotify-tools]=inotifywait
    [libsecret-tools]=secret-tool
    [dbus-x11]=dbus-launch
    [gnome-keyring]=gnome-keyring-daemon
    [dbus]=dbus-run-session
    [coreutils]=shred
)
faltando=()
for pkg in rclone inotify-tools libsecret-tools dbus-x11 gnome-keyring dbus coreutils; do
    bin="${BIN_FOR_PKG[$pkg]}"
    if ! command -v "$bin" >/dev/null 2>&1; then
        faltando+=("$pkg")
    fi
done
if [ "${#faltando[@]}" -gt 0 ]; then
    spinner "Instalando: ${faltando[*]}..." instalar_pkg "${faltando[@]}"
fi

echo "== Instalando os scripts em ~/ e ~/$STARTUP_DIR =="
mkdir -p "$STARTUP_DIR"
mv "$SCRIPT_DIR/backup-sync.sh" "$HOME/backup-sync.sh"
chmod +x "$HOME/backup-sync.sh"
mv "$SCRIPT_DIR/backup-sync-start" "$STARTUP_DIR/backup-sync-start"
chmod +x "$STARTUP_DIR/backup-sync-start"

if [ "$MODO_PREPARAR" = "yes" ]; then
    echo
    echo "== Modo --preparar: parando aqui de propósito =="
    echo "Os scripts já estão em $HOME/backup-sync.sh e $STARTUP_DIR/backup-sync-start,"
    echo "prontos pra serem capturados numa ISO (remaster)."
    echo "NÃO fiz o login do Google Drive nem mexi no Keyring — isso fica pra"
    echo "cada máquina real, rodando este script de novo SEM a flag --preparar."
    echo "Esta pasta ($SCRIPT_DIR) NÃO foi apagada, pra você poder reusar em outras máquinas."
    exit 0
fi

# --- Sessão D-Bus + Keyring "headless" (sem prompt gráfico) ---
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    eval "$(dbus-launch --sh-syntax)"
fi
if [ -z "${GNOME_KEYRING_CONTROL:-}" ]; then
    eval "$(printf '' | gnome-keyring-daemon --unlock --components=secrets)"
fi

echo "== Criando remote '$REMOTE_NAME' (vai abrir o navegador) =="
rclone config create "$REMOTE_NAME" drive scope drive

CONF_PATH="$(rclone config file | tail -n1)"

echo "== Extraindo token e guardando no Keyring =="
TOKEN="$(rclone config show "$REMOTE_NAME" | grep '^token' | sed 's/^token = //')"

if [ -z "$TOKEN" ]; then
    echo "ERRO: não consegui extrair o token. Abortando."
    exit 1
fi

printf '%s' "$TOKEN" | secret-tool store --label="rclone-$REMOTE_NAME" service rclone remote "$REMOTE_NAME"

echo "== Removendo token em texto plano do rclone.conf =="
sed -i '/^token/d' "$CONF_PATH"

echo "== Iniciando o serviço agora (sem esperar reboot) =="
"$STARTUP_DIR/backup-sync-start"
sleep 2

echo "== Concluído. Rodando em background e habilitado a cada boot via $STARTUP_DIR. =="
pgrep -af backup-sync.sh || echo "AVISO: não encontrei o processo rodando, confira $HOME/.backup-sync.log"

echo "== Destruindo pasta de origem (shred + remoção definitiva) =="
cd "$HOME"
find "$SCRIPT_DIR" -type f -exec shred -vzu {} \;
rm -rf "$SCRIPT_DIR"
echo "== Pasta de origem destruída. Nada restou em $SCRIPT_DIR =="
