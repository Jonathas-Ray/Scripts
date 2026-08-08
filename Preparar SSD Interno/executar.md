# Preparar um SSD interno (swap + reserva + dados, ou só swap)

Script genérico: funciona tanto de dentro de um Live USB quanto **depois
de uma instalação normal já feita direto no computador** (ex: um PC de
2GB de RAM, instalado direto, sem ser Live USB) — nesse segundo caso, é
só rodar o script já dentro do sistema instalado, como root.

## Modo 1 — COMPLETO

Pensado pro SSD "companheiro" do Live USB (ou qualquer disco que você
queira dedicar do zero). **Apaga o disco inteiro escolhido** — não tem
desfazer.

1. Lista só discos **internos** (exclui USB/removível).
2. Pede o nome exato do disco + **confirma duas vezes** (nome do disco
   de novo), por ser o disco inteiro.
3. Cria GPT com 3 partições: **SWAP** (tamanho que você escolher, padrão
   12GB) + **RESERVA** (20GB, ext4, pronta pra virar instalação completa
   no futuro) + **DADOS** (resto, ext4).
4. Ativa a swap e ajusta `vm.swappiness=1` ao final.

## Modo 2 — SÓ SWAP

Pensado pra uma máquina que **já tem um sistema instalado** e você só
quer adicionar swap, sem mexer no que já existe.

1. Você escolhe o disco e o tamanho da swap (o script mostra a RAM atual
   como referência).
2. O script procura espaço **livre não particionado** nesse disco:
   - Se achar espaço suficiente, cria uma **partição de swap** nova ali
     (não toca nas partições existentes).
   - Se não achar (comum depois de uma instalação normal, que costuma
     usar o disco inteiro), cria um **arquivo de swap** (`swapfile`)
     dentro de uma partição ext4/xfs/btrfs já existente que você indicar
     — método padrão usado pelo próprio Ubuntu.
3. Ativa a swap e ajusta `vm.swappiness=1` ao final, nos dois casos.

## Rodar

```sh
sh preparar-ssd.sh
```

Escolha o modo quando o script perguntar. Leia a lista de discos com
atenção antes de confirmar.
