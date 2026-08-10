# Pendrive Máquina A: instalação normal, não live+persistência (mudou de plano)

**Mudança de rota (2026-08-10):** o plano original desta pasta era live-boot
com persistência via `casper-rw` (script `gravar-liveusb.sh`, ainda aqui,
ver embaixo). Na prática, bati num bug real de ferramentas de partição
(`gdisk`/`parted`/`sgdisk`) que se recusam a escrever qualquer alteração
numa ISO híbrida já gravada — ela tem duas partições que **se sobrepõem de
propósito** (é assim que funciona boot em BIOS *e* UEFI ao mesmo tempo), e
isso trava a adição de uma partição nova depois do `dd`, sem exceção nas
ferramentas testadas. Detalhe técnico + tentativas em
[[projects_scripts_repo_puppy_mint]] se precisar revisitar.

**Solução que funcionou de verdade:** em vez de live-boot com persistência,
fazer uma **instalação normal** (Ubiquity) direto no pendrive físico — sem
sobreposição de partição nenhuma, porque um sistema instalado não tem essa
estrutura de ISO híbrida. "Sobra espaço disponível" já acontece sozinho
(partição única, você não preenche o disco todo), igual instalar num SSD
que não usa por completo.

## Como foi feito (repita esses passos pra outro pendrive)

1. **Limpar o pendrive** (apaga qualquer tabela de partição antiga):
   ```sh
   sudo wipefs -a /dev/sdX
   sudo sgdisk --zap-all /dev/sdX
   ```

2. **Abrir uma VM com o pendrive físico anexado como disco real** (não
   `-cdrom` pro disco — só a ISO vai como cdrom; o pendrive é `-drive`):
   ```sh
   sudo qemu-system-x86_64 \
     -enable-kvm -cpu host -smp 4 -m 4096 \
     -cdrom /caminho/para/mint-custom-AAAAMMDD.iso \
     -drive file=/dev/sdX,format=raw,media=disk \
     -boot d -vga virtio -display gtk -usb -device usb-tablet
   ```
   Importante: só existe **um** `-drive` na linha de comando — o instalador
   dentro da VM fisicamente não enxerga nenhum outro disco do host (nem o
   SSD do sistema, nem outros pendrives). Confirme com `lsblk` antes de
   rodar que `/dev/sdX` é mesmo o pendrive certo (tamanho + modelo/serial).

3. **Dentro da VM**, abrir o instalador ("Install Linux Mint") e escolher
   **"Apagar disco e instalar o Linux Mint"** (não "Algo mais") — cria
   EFI + partição raiz automaticamente usando o disco inteiro. Deixar LVM e
   criptografia **desmarcados**.

4. Ao terminar e pedir pra reiniciar: como é VM, **remova o cdrom (a ISO)
   antes de confirmar o reboot**, senão ela reboota de volta pro
   instalador em vez do sistema recém-instalado.

5. **No primeiro boot do sistema instalado**: o autostart
   `primeiro-login-gdrive.sh` (veja `../../Backup no GDrive via Linux/`)
   deve abrir um terminal pedindo a conta Google sozinho — **não complete
   esse login durante teste/validação**, só confirme que apareceu e feche.
   O login de verdade fica pra quando o pendrive for pra a máquina real.

6. Desligar a VM (não só fechar a janela) pra garantir que tudo foi
   gravado no pendrive de verdade.

## Depois de confirmar que está tudo funcionando

Como agora é instalação normal (não live), **Máquina A e Máquina B usam
basicamente o mesmo processo** — a diferença é só que a Máquina A passou
pelo pendrive via VM (porque era mais prático testar aqui), e a Máquina B
roda o instalador direto no hardware real dela. Depois de instalado, em
qualquer uma das duas, considere rodar
`../../Preparar SSD Interno/preparar-ssd.sh` (Modo 2 — só swap) se a RAM
for baixa.

---

## Abordagem original (live-boot + persistência via `casper-rw`)

Mantido aqui só de referência / caso um cenário futuro realmente precise de
live-boot puro (sem instalar, sessão descartável a cada boot exceto pelo
`casper-rw`) — **não é o que foi usado pra Máquina A** pelo motivo acima.

`gravar-liveusb.sh` faz: (1) patcheia `boot/grub/grub.cfg` e
`isolinux/live.cfg` da ISO pra incluir `persistent` no boot, reempacotando
com `xorriso -boot_image any replay`; (2) grava via `dd`; (3) tenta criar
uma partição `casper-rw` extra no espaço livre. O passo 3 é exatamente o
que trava com o bug de sobreposição descrito acima — **não confie nele
sem testar de novo antes de usar**. Segurança do `dd` já é a lógica
invertida do `preparar-ssd.sh` (só aceita disco removível, confirma nome
duas vezes).

```sh
sudo sh gravar-liveusb.sh /caminho/para/mint-custom-AAAAMMDD.iso
```
