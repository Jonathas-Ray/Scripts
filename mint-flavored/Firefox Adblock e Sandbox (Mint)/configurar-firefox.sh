#!/bin/sh
set -e

# ============================================
# configurar-firefox.sh (Linux Mint)
# Roda DENTRO do chroot criado pelo preparar-build.sh
# de "Mint Remaster Live" (Passo 2 do executar.md dali)
# — assim já sai pronto na ISO, sem precisar rodar de
# novo em cada máquina real.
#
# Instalação NORMAL do Firefox (sem sandbox por app):
# Firejail já causou problema real nesta própria máquina
# (Ubuntu) antes — não vale o risco de repetir isso numa
# ISO que vai rodar em máquinas variadas, sem chance de
# debugar in loco se travar. Pasta ainda se chama "...e
# Sandbox (Mint)" por vir assim de antes; o conteúdo aqui
# é só o adblock forçado mesmo.
#
# uBlock Origin via política oficial do Firefox
# (policies.json / ExtensionSettings, force_installed) —
# não é só "tirar banner visual", ele bloqueia trackers e
# scripts pesados ANTES de carregar, que é o que realmente
# come RAM/processamento numa máquina fraca (mesmo raciocínio
# da versão Puppy). Isso funciona no Mint porque o Firefox
# aqui é .deb normal (build própria da equipe do Mint) — no
# Ubuntu puro, que empurra Firefox como snap, policies.json
# não tem efeito.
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

command -v apt-get >/dev/null 2>&1 || { echo "ERRO: apt-get não encontrado."; exit 1; }

echo "== Verificando/instalando o Firefox =="
if ! command -v firefox >/dev/null 2>&1; then
    spinner "Instalando Firefox..." apt-get install -y firefox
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
echo "== Concluído =="
echo "Reinicie o Firefox (se estiver aberto) pra ele buscar o uBlock Origin"
echo "na próxima abertura — as políticas só são lidas na inicialização."
