#!/usr/bin/env fish

# ============================================
# setup.fish
# Roda UMA VEZ por máquina. Faz login no Drive,
# guarda o token no GNOME Keyring, remove o token
# do disco e ativa o serviço de sync automático.
# ============================================

set REMOTE_NAME "gdrive-backup"
set SCRIPT_DIR (dirname (status --current-filename))

echo "== Verificando dependências =="
for pkg in rclone inotify-tools libsecret-tools
    if not command -v (string replace "libsecret-tools" "secret-tool" $pkg) >/dev/null 2>&1
        echo "Instalando $pkg..."
        sudo apt install -y $pkg
    end
end

echo "== Criando remote '$REMOTE_NAME' (vai abrir o navegador) =="
rclone config create $REMOTE_NAME drive scope drive

set CONF_PATH (rclone config file | tail -n1)

echo "== Extraindo token e guardando no GNOME Keyring =="
set TOKEN (rclone config show $REMOTE_NAME | grep '^token' | sed 's/^token = //')

if test -z "$TOKEN"
    echo "ERRO: não consegui extrair o token. Abortando."
    exit 1
end

echo -n "$TOKEN" | secret-tool store --label="rclone-$REMOTE_NAME" service rclone remote $REMOTE_NAME

echo "== Removendo token em texto plano do rclone.conf =="
# mantém só type/scope, tira o token do arquivo em disco
sed -i '/^token/d' $CONF_PATH

echo "== Instalando serviço systemd (usuário) =="
mkdir -p ~/.config/systemd/user
mv "$SCRIPT_DIR/backup-sync.fish" ~/backup-sync.fish
chmod +x ~/backup-sync.fish
mv "$SCRIPT_DIR/backup-sync.service" ~/.config/systemd/user/backup-sync.service

systemctl --user daemon-reload
systemctl --user enable --now backup-sync.service

echo "== Concluído. Serviço rodando e habilitado no boot. =="
systemctl --user status backup-sync.service --no-pager

echo "== Destruindo pasta de origem (shred + remoção definitiva) =="
cd ~
if not command -v shred >/dev/null 2>&1
    sudo apt install -y coreutils
end
find "$SCRIPT_DIR" -type f -exec shred -vzu {} \;
rm -rf "$SCRIPT_DIR"
echo "== Pasta de origem destruída. Nada restou em $SCRIPT_DIR =="
