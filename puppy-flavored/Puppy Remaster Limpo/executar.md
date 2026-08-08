# Gerar uma ISO limpa a partir do LiveUSB configurado

Sim, dá pra usar o LiveUSB pra instalar/configurar tudo que você quer e
depois gerar uma ISO nova sem herdar características desta máquina
específica. O Puppy já tem essa ferramenta embutida (`remasterpup2`).

## Por que isso não é 100% automático

Pesquisei em fóruns por alternativas totalmente não-interativas
(Woofy, makepup, Simple-Remaster) — nenhuma servia: ou não tem a mesma
proteção contra vazar configuração de hardware que o `remasterpup2` tem,
ou é uma ferramenta pra compilar uma distro do zero (perderia tudo que
você configurou), ou é um add-on de terceiros sem código-fonte acessível
pra eu verificar se ainda funciona no FossaPup64. O `remasterpup2` tem
~10 caixas de diálogo gráficas e o texto delas muda com o idioma do
sistema — arriscado demais tentar automatizar às cegas sem poder testar
numa máquina Puppy real.

## O que vai (e o que NÃO vai) pra dentro da ISO

O remaster empacota o que estiver no disco **agora**, não só os pacotes
que o `apt` baixar. Isso inclui os scripts que a gente escreveu:

- **DEVE estar pronto antes de gerar a ISO** (assim todo boot já vem com):
  - `Backup no GDrive 4Puppy/setup.sh --preparar` — instala dependências
    e deixa `~/backup-sync.sh` + `~/Startup/backup-sync-start` no lugar.
    **Use a flag `--preparar`, não o `setup.sh` normal** — o normal faz
    login na sua conta do Google Drive, e isso ficaria gravado dentro da
    ISO (toda máquina que desse boot nela usaria sua conta).
  - `Puppy Loja de Apps/instalar-synaptic.sh` — se você quiser o Synaptic
    já vindo pronto.
- **NÃO deve estar feito/instalado antes de gerar a ISO**:
  - O login de verdade no Google Drive (`setup.sh` sem a flag) — isso é
    específico de cada máquina/conta, faz depois, já com a ISO final.
  - **Claude Code** (`Em caso de desespero/Em caso de desespero.sh`), se
    você o usou pra te ajudar na configuração — programa e login ficam
    em `~/.claude`, específicos da sua conta pessoal. Rode
    `limpar-apos-gerar-iso.sh` (remove isso automaticamente) antes de
    remasterizar.
  - A partição `SETUBAL` de persistência e o SSD "companheiro" — são do
    disco físico, não entram na ISO de jeito nenhum.

O `gerar-iso.sh` (abaixo) já mostra esse lembrete e pausa antes de
continuar.

## Passo 1 — Gerar a ISO

```sh
sh gerar-iso.sh
```

Isso faz automaticamente:
- lembrete do que preparar antes (acima)
- limpeza de identidade da máquina (chama `limpar-antes-de-remasterizar.sh`)
- checagem/instalação de dependências (`squashfs-tools`, `genisoimage`,
  `syslinux-utils`)
- mostra o espaço livre disponível

E depois **abre o `remasterpup2` e te guia tela por tela**, pausando e
esperando você apertar Enter depois de responder cada uma — a resposta
mais importante é sempre responder **"Não"** quando ele perguntar sobre
customizar `/etc` pro hardware desta máquina.

Ao final, tenta achar a ISO gerada automaticamente, copia pra
`~/puppy-custom-AAAAMMDD.iso`, calcula o checksum SHA256, e guarda onde
ficou a pasta de build (pro passo 2).

## Passo 2 — Limpar o que só serviu pra gerar a ISO

**Só depois de conferir que a ISO está boa** (testada, ou copiada em
lugar seguro):

```sh
sh limpar-apos-gerar-iso.sh
```

Remove:
- a pasta de build (`puppylivecdbuild/`, pode ter alguns GB) — com confirmação
- arquivos temporários do `remasterpup2` — automático
- **Claude Code, programa e login (`~/.claude`)** — automático, sem
  perguntar (login pessoal não pode ir pra dentro da ISO de jeito nenhum)
- os pacotes usados só pra gerar a ISO (`squashfs-tools`, `genisoimage`,
  `syslinux-utils`) — com confirmação; nenhum outro script desta coleção
  depende deles

Não mexe na ISO final nem no backup automático já configurado.

## Ressalva

Há relatos em fóruns de que o `remasterpup2` está sem manutenção há um
tempo e pode não se comportar exatamente como documentado em builds mais
novos. Se alguma tela não bater com o que o script descreve, siga a
lógica geral (recusar customização de hardware/etc, aceitar criar a
ISO) e me avise pra eu ajustar o roteiro.

Vale testar o resultado (dar boot na ISO gerada, numa VM ou noutro
pendrive) antes de confiar nela como definitiva.
