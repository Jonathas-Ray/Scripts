# Comandos manuais

Só isso precisa ser digitado no terminal. O resto é automático.

## 1. Clonar/baixar os arquivos do repositório

```sh
git clone https://github.com/seu-usuario/seu-repo.git
cd seu-repo
```

## 2. Rodar o setup (uma única vez por máquina)

```sh
chmod +x setup.sh
./setup.sh
```

Isso vai:
- instalar `rclone`, `inotify-tools`, `libsecret-tools` se faltar
- abrir o navegador pra login/autorização no Google Drive
- guardar o token no GNOME Keyring
- mover `backup-sync.sh` e `backup-sync.service` pros lugares corretos (`~/` e `~/.config/systemd/user/`)
- ativar o serviço de sync automático no boot
- **apagar de forma definitiva (shred) a pasta clonada do repositório**, incluindo `setup.sh` e este `executar.md`

Depois de rodar, a pasta do `git clone` não existe mais — só sobra o serviço rodando em background.

## 3. Conferir se está rodando

```sh
systemctl --user status backup-sync.service
```

## 4. Ver o log de sincronização (se precisar debugar)

```sh
tail -f ~/.backup-sync.log
```

---

Depois do passo 2, não precisa mexer em nada mais. O serviço sobe sozinho a cada boot e sincroniza sozinho a cada alteração em `~/Documentos`.

> Requer um Ubuntu-based com systemd e uma sessão gráfica com keyring já ativo (Ubuntu, Mint, Pop!_OS, Zorin etc.). Para distros minimalistas sem systemd/keyring (ex: Puppy Linux), use a versão em `Backup no GDrive 4Puppy/`.

## Preparando dentro de uma ISO customizada (flag `--preparar`)

O login continua sendo feito **por máquina real** (é a sua conta Google
— não dá pra gravar isso na ISO sem virar uma chave de acesso pra
qualquer um que pegue o pendrive/arquivo, veja o motivo em
`../mint-flavored/Mint Remaster Live/executar.md`). O que muda: você
não precisa **lembrar de rodar nada** — um terminal abre sozinho
pedindo a conta Google no primeiro login gráfico de cada máquina.

### Dentro do chroot (Passo 2 do Mint Remaster Live)

```sh
mkdir -p /opt/gdrive-backup
cp -r "Backup no GDrive via Linux" /opt/gdrive-backup/
cp /opt/gdrive-backup/"Backup no GDrive via Linux"/primeiro-login-gdrive.sh /usr/local/bin/
chmod +x /usr/local/bin/primeiro-login-gdrive.sh
cp /opt/gdrive-backup/"Backup no GDrive via Linux"/primeiro-login-gdrive.desktop /etc/xdg/autostart/

cd /opt/gdrive-backup/"Backup no GDrive via Linux"
bash setup.sh --preparar
```

Isso só instala as dependências (`rclone` etc.) e para — **sem** login,
sem tocar em arquivo de nenhum usuário. A pasta em
`/opt/gdrive-backup/` fica intacta na ISO, é ela que o autostart chama
depois.

### Em cada máquina real (automático)

1. Primeiro login gráfico de qualquer usuário: abre um terminal
   ("Configurar backup no Google Drive"), roda `setup.sh` (sem a flag)
   **como aquele usuário**.
2. O navegador abre pedindo a conta Google — você loga normalmente.
3. Token vai pro GNOME Keyring, `backup-sync.sh` + a unit do systemd
   ficam prontos no `~` daquele usuário, o serviço é habilitado e
   iniciado.
4. A pasta `/opt/gdrive-backup/Backup no GDrive via Linux/` se
   autodestrói (shred) — nos próximos logins (desse ou de outro
   usuário), `primeiro-login-gdrive.sh` não encontra mais nada e não
   faz nada.

Se você fechar o terminal antes de terminar (ex: cancelar o login), a
pasta não é apagada — o próximo login tenta de novo do zero.
