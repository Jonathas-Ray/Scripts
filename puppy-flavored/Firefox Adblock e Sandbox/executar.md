# Firefox: adblock forçado + sandbox nativo do Puppy

Duas coisas independentes, no mesmo script:

## 1. uBlock Origin instalado à força

Usa a política oficial do Firefox (`policies.json` /
`ExtensionSettings`, mecanismo de empresa/enterprise) pra instalar o
uBlock Origin sem precisar abrir a loja de extensões manualmente. Não é
só "tirar banner visual" — ele bloqueia trackers e scripts pesados
**antes** de carregar, que é o que mais come RAM/processamento numa
máquina fraca.

## 2. Firefox sempre isolado no usuário `spot`

Usei o mecanismo **nativo do Puppy** (`spot`, um usuário sem acesso a
nada fora de `/root/spot`) em vez de Firejail. Motivo: Firejail é um
binário SUID-root, e como no Puppy tudo já roda como root, o isolamento
dele fica bem mais fraco ali (root já contorna boa parte das proteções),
além de já ter tido um CVE de escalonamento de privilégio
(CVE-2022-31214). O `spot` é mais leve, já vem no sistema, e dá um
isolamento de verdade (usuário do sistema operacional diferente, não só
uma camada de processo).

**Efeito colateral esperado:** depois de rodar isso, os downloads feitos
pelo Firefox e o perfil dele passam a ficar em `/root/spot`, não mais em
`/root`. Se você tinha bookmarks/perfil salvos rodando como root antes,
eles não aparecem automaticamente — é o comportamento esperado do
isolamento (o `spot` literalmente não vê os arquivos do root).

## Rodar

```sh
sh configurar-firefox.sh
```

Se o Firefox já estiver aberto, feche e abra de novo — as políticas de
extensão só são lidas na inicialização.
