#!/usr/bin/env bash
set -u

# ============================================
# backup-sync.sh
# Roda em background (via systemd). Monitora a
# pasta local e sincroniza com o Drive sempre que
# detecta alteração. Token vem do GNOME Keyring,
# nunca fica em texto plano no disco.
# ============================================

REMOTE_NAME="gdrive-backup"
LOCAL_DIR="$HOME/Documentos"
REMOTE_DIR="$REMOTE_NAME:Backup"

LOG="$HOME/.backup-sync.log"
INIT_FLAG="$HOME/.backup-sync-initialized"
TMP_CONF="/dev/shm/rclone-$USER.conf"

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
