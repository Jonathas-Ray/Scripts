# Gerar uma ISO Mint XFCE personalizada (chroot, não live-boot)

Roda direto no seu Ubuntu/Mint normal, com `sudo`. **Não precisa dar boot
em nada ao vivo, nem numa VM** — o chroot isola a customização numa
pasta, seu sistema continua rodando normal ao lado.

## Por que chroot em vez do `remasterpup2` do Puppy

O Puppy tem uma ferramenta gráfica que "tira uma foto" da sessão live
rodando. O Mint/Ubuntu não tem um equivalente de 1 clique tão maduro
(as opções — Cubic, remaster manual — ou são só GUI interativa, ou
exigem escrever os passos na mão). Optamos pelo caminho manual
(squashfs + xorriso) porque dá liberdade total de customização e é
100% scriptável — sem caixas de diálogo cegas como as ~10 do
remasterpup2.

## O que vai (e o que NÃO vai) pra dentro da ISO

Igual ao lembrete que o `gerar-iso.sh` do Puppy mostrava:

- **DEVE estar pronto antes de sair do chroot**:
  - `Backup no GDrive via Linux/setup.sh --preparar` — deixa o backup
    pronto sem logar com a SUA conta.
  - `Firefox Adblock e Sandbox (Mint)/configurar-firefox.sh`.
  - `reduzir-servicos.sh` (nesta mesma pasta) — desativa
    cups/cups-browsed/avahi (descoberta de impressora/rede) e o
    mintwelcome no login. Não mexe em Bluetooth de propósito (varia por
    máquina real). Reversível a qualquer momento (`systemctl unmask`).
  - `ajustar-memoria.sh` (nesta mesma pasta) — `vm.swappiness=1` (usa
    RAM inteira antes de tocar na swap) + `earlyoom` (mata sozinho o
    processo que mais come RAM antes do sistema travar de vez) +
    `zram-tools` (swap comprimida em RAM, menos tranco quando a swap
    for mesmo usada).
- **NÃO deve entrar no chroot**:
  - Login de verdade no Google Drive (`setup.sh` sem a flag) — isso é
    de cada máquina/conta, faz depois, já com a ISO final instalada/rodando.
  - Claude Code (`Em caso de desespero.sh`) — nunca rode isso dentro do
    chroot. Como aqui a customização acontece numa pasta isolada (não na
    sua sessão real), esse risco é menor que era no Puppy, mas mesmo
    assim: não instale.

## Passo 1 — Preparar o chroot

```sh
sudo bash "preparar-build.sh" [versão] [edição]
# ex.: sudo bash preparar-build.sh 22.3 xfce   (padrão se você não passar nada)
```

Isso baixa a ISO oficial (se ainda não tiver uma em
`~/mint-remaster-build/iso-original/`), confere o checksum SHA256 contra
o oficial do mirror, monta ela, extrai o squashfs, e **te deixa dentro
de um chroot** pronto pra customizar.

## Passo 2 — Customizar (você está dentro do chroot agora)

Copie os scripts que quiser rodar pra dentro do chroot antes (ou aponte
o `git clone`/pasta pra lá) e rode o que deve ficar na ISO (veja a lista
acima). Quando terminar, `exit` pra sair.

## Passo 3 — Limpar identidade (ainda como root, fora do chroot é tarde)

Antes de sair do chroot, rode, **de dentro dele**:

```sh
sh limpar-identidade.sh
```

(copie o script pra dentro do chroot antes, ou rode via
`chroot "$CHROOT_DIR" sh -c "$(cat limpar-identidade.sh)"` do lado de
fora)

## Passo 4 — Gerar a ISO

Depois de sair do chroot (`exit`):

```sh
sudo bash "gerar-iso.sh"
```

Desmonta os binds, reempacota o squashfs, e remonta a ISO reaproveitando
os parâmetros de boot ORIGINAIS (via
`xorriso -report_el_torito as_mkisofs`) — evita ter que adivinhar
offsets de BIOS/UEFI/Secure Boot na mão. Gera
`~/mint-custom-AAAAMMDD.iso` + checksum.

**Teste o boot dessa ISO (BIOS e UEFI, numa VM ou pendrive de teste)
antes de confiar nela como definitiva** — esta é a parte mais arriscada
do processo manual.

## Passo 5 — Limpar o que só serviu pra gerar a ISO

```sh
sudo sh limpar-apos-gerar-iso.sh
```

## Depois de ter a ISO testada e boa

Máquina A (pendrive) e Máquina B (2GB RAM, instalação em disco) acabam
usando o **mesmo processo**: instalação normal (Ubiquity), não live-boot.
Veja `../Live USB Persistencia (Mint)/executar.md` pro passo a passo real
da Máquina A (rodado via VM com o pendrive físico anexado como disco) — a
Máquina B roda o mesmo instalador direto no hardware dela. O plano
original de live+persistência (`casper-rw`) esbarrou num bug de
ferramentas de partição com ISO híbrida — detalhes lá.

Depois de instalado (nas duas), considere rodar
`../../Preparar SSD Interno/preparar-ssd.sh` (Modo 2 — só swap) se a RAM
for baixa.
