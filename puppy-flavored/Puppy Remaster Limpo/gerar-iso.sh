#!/bin/sh
set -e

# ============================================
# gerar-iso.sh
# Roda DENTRO do Puppy, depois de configurar tudo
# que você quer que fique na ISO nova.
#
# Não deu pra automatizar 100% o remasterpup2
# (ferramenta oficial do Puppy pra isso): ele tem
# ~10 caixas de diálogo gráficas, o texto delas
# muda de idioma (gettext) e uma das respostas
# (customização de hardware) é justamente o que
# esse processo existe pra evitar — interceptar
# tudo às cegas, sem poder testar numa máquina
# Puppy real, era arriscado demais (podia gerar uma
# ISO com a config desta máquina sem eu perceber).
#
# Este script cuida da parte automática e segura
# (limpeza de identidade + dependências) e te guia
# tela por tela pelo remasterpup2, pausando pra você
# confirmar cada etapa antes de mostrar a próxima.
# ============================================

pausa() {
    printf "\n>>> %s\n" "$1"
    printf "    Pressione ENTER depois de fazer isso: "
    read -r _
}

# mostra spinner com tempo decorrido enquanto $@ roda em background
spinner() {
    msg="$1"
    shift
    logfile="$(mktemp)"
    "$@" >"$logfile" 2>&1 &
    pid=$!
    sp='/-\|'
    i=0
    inicio=$(date +%s)
    while kill -0 "$pid" 2>/dev/null; do
        i=$(( (i + 1) % 4 ))
        frame=$(printf '%s' "$sp" | cut -c$((i + 1)))
        printf '\r%s %s (%ss)  ' "$msg" "$frame" "$(($(date +%s) - inicio))"
        sleep 0.2
    done
    if wait "$pid"; then
        status=0
    else
        status=$?
    fi
    if [ "$status" -eq 0 ]; then
        printf '\r%s OK (%ss)          \n' "$msg" "$(($(date +%s) - inicio))"
    else
        printf '\r%s FALHOU (%ss)          \n' "$msg" "$(($(date +%s) - inicio))"
    fi
    cat "$logfile"
    rm -f "$logfile"
    return "$status"
}

echo "== Passo 0/4: o que vai (e o que NÃO vai) pra dentro da ISO =="
echo "O remaster captura o que estiver no disco AGORA — não é só 'os pacotes"
echo "que o apt baixar', são também os SCRIPTS que a gente colocou (backup"
echo "automático, etc). Antes de continuar, confira:"
echo
echo "  DEVE estar pronto agora (fica gravado na ISO, todo boot já vem com isso):"
echo "  - Backup no GDrive 4Puppy: rode 'sh setup.sh --preparar' (NÃO o setup.sh"
echo "    normal — esse faz login na SUA conta do Google, o que NÃO pode ir pra"
echo "    dentro da ISO). Isso deixa ~/backup-sync.sh e ~/Startup/backup-sync-start"
echo "    no lugar, prontos, mas sem login."
echo "  - Puppy Loja de Apps: rode 'sh instalar-synaptic.sh' agora, se quiser."
echo
echo "  NÃO deve estar feito/instalado agora (é específico desta máquina, não da ISO):"
echo "  - Login de verdade no Google Drive (isso cada máquina real faz depois,"
echo "    rodando 'sh setup.sh' sem a flag)."
echo "  - Claude Code ('Em caso de desespero.sh'), se você instalou pra te ajudar"
echo "    na configuração — programa E login ficam em ~/.claude, específicos da"
echo "    sua conta. Rode 'limpar-apos-gerar-iso.sh' (que já remove isso) ANTES"
echo "    de continuar, se instalou."
echo "  - A partição SETUBAL de persistência e o SSD companheiro são coisas do"
echo "    PENDRIVE/disco físico, não entram na ISO de jeito nenhum."
echo
printf "Já preparou tudo que quer que fique pronto na ISO (e removeu o que não pode)? Pressione ENTER pra continuar: "
read -r _

echo
echo "== Passo 1/4: limpeza de identidade da máquina (SSH, udev) =="
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -x "$SCRIPT_DIR/limpar-antes-de-remasterizar.sh" ]; then
    sh "$SCRIPT_DIR/limpar-antes-de-remasterizar.sh"
else
    echo "AVISO: limpar-antes-de-remasterizar.sh não encontrado ao lado deste script. Pulei essa etapa."
fi

echo
echo "== Passo 2/4: checando dependências =="
FALTANDO=""
for BIN_PKG in mksquashfs:squashfs-tools mkisofs:genisoimage isohybrid:syslinux-utils; do
    BIN="${BIN_PKG%%:*}"
    PKG="${BIN_PKG##*:}"
    command -v "$BIN" >/dev/null 2>&1 || FALTANDO="$FALTANDO $PKG"
done
if [ -n "$FALTANDO" ]; then
    spinner "Instalando:$FALTANDO..." sh -c "apt-get install -y $FALTANDO 2>/dev/null || pkg install -y $FALTANDO"
fi

echo
echo "== Passo 3/4: espaço livre disponível pra construir a ISO =="
df -h 2>/dev/null | grep -vE '^(tmpfs|overlay|devtmpfs)'
echo "(o remasterpup2 vai te pedir pra escolher uma partição GRAVÁVEL com"
echo " espaço livre suficiente pra construir a ISO — geralmente uns 500MB-1GB)"

echo
echo "== Passo 4/4: remasterpup2 — vou abrir agora, siga o roteiro abaixo =="
echo "Ele vai mostrar várias telas. Eu aviso uma de cada vez, na ordem em que"
echo "normalmente aparecem; responda no remasterpup2 e volte aqui pra confirmar."

MARCADOR="/tmp/.gerar-iso-marcador"
touch "$MARCADOR"

remasterpup2 &

pausa "Tela de boas-vindas ('takes a snapshot of your current system'): clique OK."
pausa "Escolha a PARTIÇÃO DE TRABALHO: escolha uma gravável com espaço livre suficiente (veja o Passo 3 acima)."
pausa "Se aparecer aviso de que a pasta 'puppylivecdbuild' já existe (de um build anterior): clique em 'Erase' se estiver em dúvida."
pausa "Se aparecer pergunta pra reaproveitar um .sfs já existente sem mudanças: responda NÃO."
pausa "'Deseja criar o driver separado (zdrv.sfs)?': responda NÃO."
pausa "Escolha de compressão: escolha 'xz' (padrão, primeira opção)."
pausa "*** CRÍTICO *** 'Deseja customizar /etc pro seu hardware (mouse/teclado/vídeo)?': responda NÃO — essa resposta é o que mantém a ISO utilizável em outras máquinas, sem travar nesta aqui."
pausa "Mensagem 'quase pronto pra criar a ISO': clique OK (a menos que você queira adicionar arquivos manualmente antes)."
pausa "'Criar o arquivo .iso agora?': responda SIM."
pausa "Se pedir um ID de volume (Volume ID): digite algo como PUPPYCUSTOM, ou deixe em branco/padrão."
pausa "Aguarde a mensagem final confirmando que o .iso foi criado, e feche o remasterpup2."

echo
echo "== Procurando a ISO gerada =="
ISO_ENCONTRADA="$(find / \( -path /proc -o -path /sys \) -prune -o -iname 'custom-puppy*.iso' -newer "$MARCADOR" -print 2>/dev/null | head -n1)"
rm -f "$MARCADOR"

if [ -z "$ISO_ENCONTRADA" ]; then
    echo "Não encontrei a ISO automaticamente."
    echo "Rode manualmente: find / -iname 'custom-puppy*.iso' 2>/dev/null"
    exit 0
fi

echo "Encontrada: $ISO_ENCONTRADA"
DESTINO="$HOME/puppy-custom-$(date +%Y%m%d).iso"
cp -v "$ISO_ENCONTRADA" "$DESTINO"

echo
echo "== Checksum (guarde pra conferir integridade depois de copiar/gravar) =="
sha256sum "$DESTINO" | tee "$DESTINO.sha256.txt"

WKGMNTPT="$(dirname "$ISO_ENCONTRADA")"
echo "$WKGMNTPT" > "$HOME/.gerar-iso-ultima-pasta-build"

echo
echo "== Pronto: $DESTINO =="
echo "Pasta de trabalho do build: $WKGMNTPT"
echo "Depois de conferir que a ISO ($DESTINO) está boa, rode"
echo "'sh limpar-apos-gerar-iso.sh' pra apagar os arquivos que só serviram"
echo "pra gerar a ISO (a pasta de build pode ter alguns GB)."
