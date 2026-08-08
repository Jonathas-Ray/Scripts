# Comandos manuais (versão Puppy Linux / FossaPup64)

Só isso precisa ser digitado no terminal. O resto é automático.

## Por que essa versão é diferente da `Backup no GDrive via Linux/`

Puppy não tem **systemd** (usa o init próprio dele, tipo BusyBox init com
scripts em `/etc/rc.d/`) nem um **GNOME Keyring** já rodando por padrão (não
tem GDM/sessão gráfica completa como um Ubuntu desktop normal). Então aqui:

- em vez de `systemctl --user`, o serviço sobe via `~/Startup/` (convenção
  nativa do Puppy pra rodar scripts/executáveis no início da sessão gráfica)
- antes de usar o Keyring, o próprio script sobe sua própria sessão D-Bus e
  desbloqueia um keyring "headless" com senha vazia (truque padrão de
  automação/CI, sem depender de prompt gráfico)
- as dependências são instaladas via `apt`/`dpkg` (FossaPup64 é compilado a
  partir de binários do Ubuntu Focal e tem isso funcionando), com fallback
  pro `pkg` (Puppy Package Manager) se o apt falhar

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
- instalar `rclone`, `inotify-tools`, `libsecret-tools`, `dbus-x11`, `gnome-keyring` se faltar
- abrir o navegador pra login/autorização no Google Drive
- guardar o token no Keyring (sessão D-Bus + keyring criados na hora, se necessário)
- mover `backup-sync.sh` pra `~/` e o lançador `backup-sync-start` pra `~/Startup/`
- já iniciar o serviço na hora (não precisa reiniciar pra testar)
- **apagar de forma definitiva (shred) a pasta clonada do repositório**, incluindo `setup.sh` e este `executar.md`

Depois de rodar, a pasta do `git clone` não existe mais — só sobra o serviço rodando em background.

## 2b. Preparando uma ISO customizada (Puppy Remaster Limpo)?

Se o objetivo é deixar isso pronto **dentro de uma ISO** que vai ser
distribuída pra outras máquinas, **não rode `./setup.sh` normal antes de
remasterizar** — ele faz login na SUA conta do Google Drive, e esse login
ficaria gravado dentro da ISO. Toda máquina que desse boot nela estaria
usando a sua conta.

Em vez disso, use a flag `--preparar`:

```sh
./setup.sh --preparar
```

Isso instala as dependências e deixa `~/backup-sync.sh` e
`~/Startup/backup-sync-start` prontos (então qualquer boot dessa ISO já
vem com a automação no lugar), mas **pula o login/Keyring** e **não
apaga esta pasta** — assim ela continua disponível pra você rodar o
`./setup.sh` completo (sem a flag) depois, em cada máquina real, pra
fazer o login de verdade com a conta daquela pessoa/máquina.

## 3. Conferir se está rodando

```sh
pgrep -af backup-sync.sh
```

## 4. Ver o log de sincronização (se precisar debugar)

```sh
tail -f ~/.backup-sync.log
```

---

Depois do passo 2, não precisa mexer em nada mais. O serviço sobe sozinho a
cada boot (via `~/Startup/backup-sync-start`) e sincroniza sozinho a cada
alteração em `~/Documentos`.

> **Atenção:** confira se `~/Documentos` existe e é o diretório certo pra
> essa máquina antes de rodar — Puppy normalmente roda como root (`$HOME` =
> `/root`) e pode não ter essa pasta por padrão. Ajuste `LOCAL_DIR` dentro de
> `backup-sync.sh` se precisar, antes de rodar o `setup.sh`.
