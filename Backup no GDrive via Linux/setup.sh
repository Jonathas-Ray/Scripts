#!/usr/bin/env bash
set -e

# ============================================
# setup.sh
# Roda UMA VEZ por máquina. Faz login no Drive,
# guarda o token no GNOME Keyring, remove o token
# do disco e ativa o serviço de sync automático.
# Assume um Ubuntu-based "normal" (systemd + sessão
# gráfica com keyring já disponível via login).
#
# Flag --preparar: só instala as dependências (rclone
# etc.) e para — SEM login, SEM tocar em arquivo de
# usuário nenhum, SEM autodestruir esta pasta. Pensado
# pra rodar dentro do chroot de "Mint Remaster Live"
# (Passo 2), com esta pasta já copiada pra um local
# público e fixo (/opt/gdrive-backup/ — veja
# executar.md), porque em cada máquina real quem chama
# este script de novo (SEM a flag) não é mais eu: é o
# gatilho de autostart "Primeiro Login" (veja
# primeiro-login/), rodando como o usuário real de cada
# máquina. Por isso o login OAuth de verdade só acontece
# ali, nunca aqui.
# ============================================

MODO_PREPARAR="no"
[ "$1" = "--preparar" ] && MODO_PREPARAR="yes"

REMOTE_NAME="gdrive-backup"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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
declare -A BIN_FOR_PKG=( [rclone]=rclone [inotify-tools]=inotifywait [libsecret-tools]=secret-tool [coreutils]=shred )
faltando=()
for pkg in rclone inotify-tools libsecret-tools coreutils; do
    bin="${BIN_FOR_PKG[$pkg]}"
    if ! command -v "$bin" >/dev/null 2>&1; then
        faltando+=("$pkg")
    fi
done
if [ "${#faltando[@]}" -gt 0 ]; then
    echo "Instalando: ${faltando[*]}"
    sudo -v # pede a senha agora, em primeiro plano (senão o spinner engoliria o prompt)
    spinner "Instalando..." sudo apt-get install -y "${faltando[@]}"
fi

if [ "$MODO_PREPARAR" = "yes" ]; then
    echo
    echo "== Modo --preparar: parando aqui de propósito =="
    echo "Dependências instaladas. Esta pasta ($SCRIPT_DIR) continua intacta"
    echo "(nada foi movido/apagado) — é o gatilho de 'Primeiro Login' de cada"
    echo "máquina real que vai chamar este script de novo, sem a flag, como o"
    echo "usuário de verdade daquela máquina. NENHUM login foi feito aqui."
    exit 0
fi

echo "== Instalando o script e a unit do systemd (usuário) =="
mkdir -p ~/.config/systemd/user
cp "$SCRIPT_DIR/backup-sync.sh" ~/backup-sync.sh
chmod +x ~/backup-sync.sh
cp "$SCRIPT_DIR/backup-sync.service" ~/.config/systemd/user/backup-sync.service

echo "== Criando remote '$REMOTE_NAME' (vai abrir o navegador) =="
rclone config create "$REMOTE_NAME" drive scope drive

CONF_PATH="$(rclone config file | tail -n1)"

echo "== Extraindo token e guardando no GNOME Keyring =="
TOKEN="$(rclone config show "$REMOTE_NAME" | grep '^token' | sed 's/^token = //')"

if [ -z "$TOKEN" ]; then
    echo "ERRO: não consegui extrair o token. Abortando."
    exit 1
fi

printf '%s' "$TOKEN" | secret-tool store --label="rclone-$REMOTE_NAME" service rclone remote "$REMOTE_NAME"

echo "== Removendo token em texto plano do rclone.conf =="
sed -i '/^token/d' "$CONF_PATH"

echo "== Habilitando e iniciando o serviço agora =="
systemctl --user daemon-reload
systemctl --user enable --now backup-sync.service

echo "== Concluído. Serviço rodando e habilitado no boot. =="
systemctl --user status backup-sync.service --no-pager

echo "== Destruindo pasta de origem (shred + remoção definitiva) =="
cd ~
find "$SCRIPT_DIR" -type f -exec shred -vzu {} \;
rm -rf "$SCRIPT_DIR"
echo "== Pasta de origem destruída. Nada restou em $SCRIPT_DIR =="
