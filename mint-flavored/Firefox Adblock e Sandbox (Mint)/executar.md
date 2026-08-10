# Firefox: adblock forçado (Linux Mint)

Roda **dentro do chroot** do "Mint Remaster Live" (Passo 2 do
`executar.md` dali) — assim já sai pronto na ISO, sem precisar repetir
em cada máquina real.

## Por que não tem sandbox por app aqui (diferente do nome da pasta)

A versão Puppy usa o usuário `spot` (exclusivo daquele sistema). No
Mint, a alternativa óbvia seria Firejail — mas Firejail já deu problema
de verdade nesta própria máquina (Ubuntu) antes. Não vale o risco de
repetir isso numa ISO que vai rodar em máquinas variadas, sem chance de
debugar in loco se travar o Firefox. Por isso aqui é instalação
**normal**. A pasta manteve o nome "...e Sandbox (Mint)" de quando foi
planejada; o conteúdo é só o adblock forçado.

## uBlock Origin instalado à força

Mesma técnica da versão Puppy: política oficial do Firefox
(`policies.json` / `ExtensionSettings`, mecanismo de
empresa/enterprise), sem precisar abrir a loja de extensões
manualmente. Não é só "tirar banner visual" — ele bloqueia trackers e
scripts pesados **antes** de carregar, que é o que mais come
RAM/processamento numa máquina fraca.

Isso só funciona porque o Linux Mint empacota o Firefox como `.deb`
normal (build própria da equipe do Mint). No Ubuntu puro, que empurra
Firefox como snap, `policies.json` não tem efeito nenhum.

## Rodar

Dentro do chroot (veja "Passo 2" do `executar.md` de
`../Mint Remaster Live/`):

```sh
sh configurar-firefox.sh
```

Se o Firefox já estiver aberto (fora do chroot, numa máquina real já
instalada), feche e abra de novo — as políticas só são lidas na
inicialização.
