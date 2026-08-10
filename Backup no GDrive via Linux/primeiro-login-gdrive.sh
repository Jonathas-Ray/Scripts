#!/bin/bash

# ============================================
# primeiro-login-gdrive.sh
# Dispara sozinho no primeiro login gráfico de cada
# máquina real, via autostart (veja
# primeiro-login-gdrive.desktop). Abre um terminal
# rodando setup.sh (sem --preparar) como o usuário de
# verdade da máquina — é aí que o navegador abre pedindo
# a conta Google, uma vez por máquina, sem você precisar
# digitar nenhum comando.
#
# Idempotente/silencioso: se já rodou pra este usuário
# (~/backup-sync.sh existe) ou se a pasta de onboarding
# já se autodestruiu (outro usuário desta máquina já
# configurou), não faz nada.
# ============================================

ONBOARD_DIR="/opt/gdrive-backup/Backup no GDrive via Linux"
SETUP="$ONBOARD_DIR/setup.sh"

[ -f "$HOME/backup-sync.sh" ] && exit 0
[ -f "$SETUP" ] || exit 0

exec xfce4-terminal --title="Configurar backup no Google Drive" --hold -x bash -c "bash '$SETUP'"
