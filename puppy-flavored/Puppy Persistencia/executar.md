# Ativar persistência nativa no Puppy (FossaPup64)

Roda **uma vez**, de dentro do Puppy já booted a partir do pendrive de
64GB. Substitui o assistente gráfico "Menu > Setup > Save Session" — não
precisa passar por ele.

## Por que isso é necessário

O `dd` que gravou a ISO no pendrive só usou ~420MB dos 64GB (a ISO em si +
a partição EFI). O resto do pendrive (~58GB) ficou sem partição nenhuma.
O Puppy só ativa persistência automática quando encontra uma pasta chamada
`fossapup64save` na raiz de alguma partição ext2/3/4 — este script cria
essa partição no espaço livre e a pasta, replicando exatamente o que o
código-fonte do Puppy (`woof-CE`) procura no boot.

## Como o script decide o que fazer

1. Procura em **qualquer disco** uma partição já rotulada **`SETUBAL`**.
   Se achar, reaproveita — não cria nada, só garante a pasta
   `fossapup64save` lá dentro. Rodar o script de novo depois não faz mal
   (idempotente).
2. Se não achar nenhuma `SETUBAL`, detecta **sozinho** (sem você precisar
   digitar `sda` nem nada) qual disco tem a mídia de boot do Puppy (a
   partição iso9660), e cria uma partição ext4 nova logo depois dela,
   **no mesmo disco** — um bloco único, sem tocar nas partições
   existentes — já rotulada `SETUBAL`.

Antes de criar qualquer partição nova, o script mostra o disco detectado
e pede confirmação digitando `sim`.

## Passo a passo

1. Dê boot no pendrive de 64GB nesta máquina.
2. Conecte o pendrive onde estão estes scripts (o "pendrive dos scripts").
3. Monte esse segundo pendrive (no gerenciador de arquivos do Puppy, ou
   via `pmount`) e abra um terminal na pasta `Puppy Persistencia`.
4. Rode:

```sh
sh criar-persistencia.sh
```

5. Confira o disco que ele detectou antes de digitar `sim`.
6. Ao terminar, **reinicie** e dê boot de novo nesse mesmo pendrive. A
   partir daí o Puppy salva sozinho (persistência nativa, `PUPMODE=13`).

## Depois disso

Com a persistência ativa, dá pra rodar o `setup.sh` de
`Backup no GDrive 4Puppy/` normalmente — as mudanças feitas por ele
(pacotes instalados, `~/Startup/`, etc.) vão sobreviver a reboots. O
mesmo vale pro `instalar-synaptic.sh` de `Puppy Loja de Apps/`.
