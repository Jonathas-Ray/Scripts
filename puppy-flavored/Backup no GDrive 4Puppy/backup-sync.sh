#!/usr/bin/env bash
set -u

# ============================================
# backup-sync.sh (Puppy Linux / FossaPup64)
# Roda em loop de fundo. Puppy não sobe sozinho uma
# sessão D-Bus nem um keyring desbloqueado (não tem
# GDM/login gráfico completo como um Ubuntu normal),
# então este script garante os dois a cada início,
# antes de sincronizar. Token nunca fica em texto
# plano no disco.
# ============================================

REMOTE_NAME="gdrive-backup"
LOCAL_DIR="$HOME/Documentos"
REMOTE_DIR="$REMOTE_NAME:Backup"

LOG="$HOME/.backup-sync.log"
INIT_FLAG="$HOME/.backup-sync-initialized"
TMP_CONF="/dev/shm/rclone-$USER.conf"

# Sem sessão D-Bus (comum fora de GNOME/Puppy)? Relança dentro de uma privada.
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    exec dbus-run-session -- "$0" "$@"
fi

# Garante o keyring desbloqueado. Senha vazia: só protege contra leitura
# direta do arquivo em disco, não é pensado pra digitar senha toda hora
# num serviço que roda sozinho em loop.
if [ -z "${GNOME_KEYRING_CONTROL:-}" ]; then
    eval "$(printf '' | gnome-keyring-daemon --unlock --components=secrets 2>>"$LOG")"
fi

montar_conf() {
    local token
    token=$(secret-tool lookup service rclone remote "$REMOTE_NAME")
    if [ -z "$token" ]; then
        echo "$(date) ERRO: token não encontrado no Keyring." >> "$LOG"
        return 1
    fi
    {
        echo "[$REMOTE_NAME]"
        echo "type = drive"
        echo "scope = drive"
        echo "token = $token"
    } > "$TMP_CONF"
    chmod 600 "$TMP_CONF"
}

rodar_sync() {
    montar_conf || return 1
    if [ ! -f "$INIT_FLAG" ]; then
        echo "$(date) Primeira execução: resync..." >> "$LOG"
        rclone bisync "$LOCAL_DIR" "$REMOTE_DIR" --config "$TMP_CONF" --resync >> "$LOG" 2>&1
        touch "$INIT_FLAG"
    else
        rclone bisync "$LOCAL_DIR" "$REMOTE_DIR" --config "$TMP_CONF" >> "$LOG" 2>&1
    fi
    rm -f "$TMP_CONF"
}

echo "$(date) Iniciando backup-sync..." >> "$LOG"
rodar_sync

while true; do
    inotifywait -r -e modify,create,delete,move "$LOCAL_DIR" >> "$LOG" 2>&1
    sleep 5
    rodar_sync
done
