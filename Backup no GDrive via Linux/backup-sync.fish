#!/usr/bin/env fish

# ============================================
# backup-sync.fish
# Roda em background (via systemd). Monitora a
# pasta local e sincroniza com o Drive sempre que
# detecta alteração. Token vem do GNOME Keyring,
# nunca fica em texto plano no disco.
# ============================================

set REMOTE_NAME "gdrive-backup"
set LOCAL_DIR "$HOME/Documentos"
set REMOTE_DIR "$REMOTE_NAME:Backup"

set LOG "$HOME/.backup-sync.log"
set INIT_FLAG "$HOME/.backup-sync-initialized"
set TMP_CONF "/dev/shm/rclone-$USER.conf"

function montar_conf
    set TOKEN (secret-tool lookup service rclone remote $REMOTE_NAME)
    if test -z "$TOKEN"
        echo (date)" ERRO: token não encontrado no Keyring." >> $LOG
        return 1
    end
    echo "[$REMOTE_NAME]" > $TMP_CONF
    echo "type = drive" >> $TMP_CONF
    echo "scope = drive" >> $TMP_CONF
    echo "token = $TOKEN" >> $TMP_CONF
    chmod 600 $TMP_CONF
    return 0
end

function rodar_sync
    montar_conf; or return 1
    if not test -f $INIT_FLAG
        echo (date)" Primeira execução: resync..." >> $LOG
        rclone bisync "$LOCAL_DIR" "$REMOTE_DIR" --config $TMP_CONF --resync >> $LOG 2>&1
        touch $INIT_FLAG
    else
        rclone bisync "$LOCAL_DIR" "$REMOTE_DIR" --config $TMP_CONF >> $LOG 2>&1
    end
    rm -f $TMP_CONF
end

echo (date)" Iniciando backup-sync..." >> $LOG
rodar_sync

while true
    inotifywait -r -e modify,create,delete,move "$LOCAL_DIR" >> $LOG 2>&1
    sleep 5
    rodar_sync
end
