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
