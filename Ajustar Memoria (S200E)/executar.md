# Ajustar RAM/swap no ASUS VivoBook S200E (2GB RAM)

Roda direto na máquina já instalada (não em chroot), como root.

## Pré-requisito: swap de 6GB já criada

Antes de rodar este script, crie a partição de swap (6GB) no HD via
GParted/Calamares durante a formatação/particionamento — não dá pra
automatizar essa parte, tem que escolher disco/partição visualmente.
Confirme com:

```sh
swapon --show
free -h
```

## Rodar

```sh
sudo sh ajustar-memoria.sh
```

Isso ajusta `vm.swappiness=0` (usa a RAM toda antes de tocar na swap) e
instala/configura o `earlyoom` (mata sozinho o processo que mais come
memória antes do sistema travar de vez, reservando 10% de RAM e 10% de
swap livres).

## Sobre o erro `unit file earlyoom.service does not exist`

Se o `earlyoom` já estava instalado nesta máquina por outra via (sem o
pacote `.deb` oficial), o unit systemd pode não existir. O script detecta
isso e cria `/etc/systemd/system/earlyoom.service` na mão antes de tentar
habilitar o serviço.
