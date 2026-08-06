# Comandos manuais

Só isso precisa ser digitado no terminal. O resto é automático.

## 1. Clonar/baixar os arquivos do repositório

```fish
git clone https://github.com/seu-usuario/seu-repo.git
cd seu-repo
```

## 2. Rodar o setup (uma única vez por máquina)

```fish
chmod +x setup.fish
./setup.fish
```

Isso vai:
- instalar `rclone`, `inotify-tools`, `libsecret-tools` se faltar
- abrir o navegador pra login/autorização no Google Drive
- guardar o token no GNOME Keyring
- mover `backup-sync.fish` e `backup-sync.service` pros lugares corretos (`~/` e `~/.config/systemd/user/`)
- ativar o serviço de sync automático no boot
- **apagar de forma definitiva (shred) a pasta clonada do repositório**, incluindo `setup.fish` e este `executar.md`

Depois de rodar, a pasta do `git clone` não existe mais — só sobra o serviço rodando em background.

## 3. Conferir se está rodando

```fish
systemctl --user status backup-sync.service
```

## 4. Ver o log de sincronização (se precisar debugar)

```fish
tail -f ~/.backup-sync.log
```

---

Depois do passo 2, não precisa mexer em nada mais. O serviço sobe sozinho a cada boot e sincroniza sozinho a cada alteração em `~/Documentos`.
