#!/bin/sh
set -e

# ============================================
# configurar-firefox.sh (Puppy Linux / FossaPup64)
# Duas coisas, independentes uma da outra:
#
# 1) Adblock: usa a política oficial do Firefox
#    (policies.json / ExtensionSettings) pra forçar
#    a instalação do uBlock Origin, sem precisar
#    abrir a loja de extensões manualmente. uBlock
#    Origin não é só "bloquear propaganda visual" —
#    ele bloqueia o carregamento de trackers/scripts
#    pesados ANTES de rodar, o que é exatamente o que
#    come RAM/processamento numa máquina fraca.
#
# 2) Sandbox: usa o usuário restrito nativo do Puppy
#    ("spot") pra fazer o Firefox sempre rodar
#    isolado, sem acesso a nada fora de /root/spot.
#    NÃO usei Firejail de propósito: ele é um binário
#    SUID-root, e como no Puppy tudo já roda como
#    root, o isolamento dele fica bem mais fraco (e
#    já teve CVE de escalonamento de privilégio nele
#    - CVE-2022-31214). O 'spot' é nativo do sistema,
#    mais leve e mais adequado a esse cenário.
# ============================================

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

echo "== Verificando/instalando o Firefox =="
if ! command -v firefox >/dev/null 2>&1; then
    spinner "Instalando Firefox..." sh -c 'apt-get install -y firefox 2>/dev/null || pkg install -y firefox'
fi

echo
echo "== Configurando instalação forçada do uBlock Origin =="
POLICIES_JSON='{
  "policies": {
    "ExtensionSettings": {
      "uBlock0@raymondhill.net": {
        "install_url": "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi",
        "installation_mode": "force_installed"
      }
    }
  }
}'

for DIR in /etc/firefox/policies /usr/lib/firefox/distribution; do
    mkdir -p "$DIR"
    printf '%s\n' "$POLICIES_JSON" > "$DIR/policies.json"
    echo "Escrito: $DIR/policies.json"
done
echo "(escrevi nos dois locais possíveis, porque o certo varia um pouco"
echo " conforme como o Firefox foi empacotado; não faz mal ter nos dois)"

echo
echo "== Configurando o Firefox pra sempre rodar como usuário 'spot' =="
if ! id spot >/dev/null 2>&1; then
    echo "ERRO: usuário 'spot' não existe nesta instalação do Puppy."
    echo "Isso normalmente já vem pronto no FossaPup64; confira o gerenciador"
    echo "de usuários do sistema antes de continuar."
    exit 1
fi

if ! command -v setup-spot >/dev/null 2>&1; then
    echo "ERRO: 'setup-spot' não encontrado. Sandbox não configurado."
    exit 1
fi

setup-spot 'firefox=true'
echo "Feito: o comando/ícone 'firefox' agora sempre abre como usuário 'spot'."
echo "Downloads e perfil dele ficam em /root/spot, não em /root."

echo
echo "== Concluído =="
echo "Reinicie o Firefox (se estiver aberto) pra ele buscar o uBlock Origin"
echo "na próxima abertura — as políticas só são lidas na inicialização."
