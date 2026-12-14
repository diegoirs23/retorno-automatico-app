#!/bin/bash
# Instalador do Retorno Automático (versão completa) para Mac.
# Uso: curl -fsSL https://diegoirs23.github.io/retorno-automatico-app/instalar.sh | bash
# Usa a ferramenta oficial do Google (adb) e instala pelo cabo USB. Não muda nada no computador além de uma pasta própria.
set -u
# Tudo dentro de uma funcao: com "curl | bash" o script inteiro e lido antes de rodar.
principal(){
BASE="https://github.com/diegoirs23/retorno-automatico-app/releases/latest/download"
DIR="$HOME/Library/Application Support/RetornoAutomatico"
PKG="app.retornoautomatico"
B=$'\033[1m'; G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; N=$'\033[0m'
diga(){ printf '%s\n' "$*"; }
falhou(){ diga ""; diga "${R}$*${N}"; diga "Se precisar, chame o suporte no WhatsApp: (51) 98927-2716"; exit 1; }
mkdir -p "$DIR" || falhou "Não consegui criar a pasta do instalador."
cd "$DIR" || exit 1

diga ""; diga "${B}${G}Instalador do Retorno Automático${N}"; diga ""

# 1. Ferramenta oficial do Google para falar com o celular pelo cabo.
ADB="$DIR/platform-tools/adb"
if [ ! -x "$ADB" ]; then
  diga "1/4  Baixando a ferramenta do Google (só na primeira vez)..."
  curl -fsSL -o pt.zip "https://dl.google.com/android/repository/platform-tools-latest-darwin.zip" || falhou "Não consegui baixar. Confira a internet."
  unzip -q -o pt.zip && rm -f pt.zip || falhou "Não consegui abrir a ferramenta do Google."
else
  diga "1/4  Ferramenta do Google: ok"
fi

# 2. O aplicativo, conferido pela impressão digital publicada junto.
diga "2/4  Baixando o Retorno Automático..."
curl -fsSL -o version.json "$BASE/version.json" || falhou "Não consegui baixar. Confira a internet."
SHA=$(sed -n 's/.*"sha256":"\([0-9a-f]\{64\}\)".*/\1/p' version.json)
VER=$(sed -n 's/.*"versionName":"\([^"]*\)".*/\1/p' version.json)
curl -fsSL -o RetornoAutomatico.apk "$BASE/RetornoAutomatico.apk" || falhou "Não consegui baixar o aplicativo."
[ -n "$SHA" ] && [ "$(shasum -a 256 RetornoAutomatico.apk | cut -d' ' -f1)" = "$SHA" ] || falhou "O arquivo baixado não confere. Tente de novo."
diga "     Versão $VER conferida."

# 3. Espera o celular aparecer e autorizar.
diga "3/4  Agora o celular:"
diga ""
diga "     ${B}a)${N} Ligue a ${B}Depuração USB${N} no celular (o passo a passo está na página)."
diga "     ${B}b)${N} Ligue o celular no computador com o cabo."
diga "     ${B}c)${N} Se aparecer ${B}\"Permitir depuração USB?\"${N} no celular, toque em ${B}Permitir${N}."
diga ""
"$ADB" start-server >/dev/null 2>&1
SERIAL=""; ULTIMO=""; INICIO=$(date +%s)
while [ -z "$SERIAL" ]; do
  LISTA=$("$ADB" devices | tail -n +2 | grep -v '^$')
  QTD=$(printf '%s\n' "$LISTA" | grep -c "	device$")
  if [ "$QTD" -gt 1 ]; then ESTADO="varios"
  elif [ "$QTD" -eq 1 ]; then SERIAL=$(printf '%s\n' "$LISTA" | grep "	device$" | cut -f1); break
  elif printf '%s\n' "$LISTA" | grep -q "unauthorized"; then ESTADO="autorizar"
  else ESTADO="nada"; fi
  if [ "$ESTADO" != "$ULTIMO" ]; then
    case $ESTADO in
      varios) diga "     ${Y}Tem mais de um celular ligado. Deixe só o que vai receber o app.${N}";;
      autorizar) diga "     ${Y}Olhe o celular: toque em Permitir no aviso \"Permitir depuração USB?\".${N}";;
      nada) diga "     Esperando o celular...";;
    esac
    ULTIMO=$ESTADO
  fi
  if [ $(( $(date +%s) - INICIO )) -gt 900 ]; then falhou "O celular não apareceu. Confira a Depuração USB e o cabo (alguns cabos só carregam)."; fi
  sleep 2
done
MODELO=$("$ADB" -s "$SERIAL" shell getprop ro.product.model | tr -d '\r')
diga "     ${G}Celular encontrado: $MODELO${N}"

# 4. Instala, abre e desliga a Depuração USB.
diga "4/4  Instalando..."
SAIDA=$("$ADB" -s "$SERIAL" install -r RetornoAutomatico.apk 2>&1)
if ! printf '%s' "$SAIDA" | grep -q "Success"; then
  printf '%s' "$SAIDA" | grep -qi "INSTALL_FAILED_USER_RESTRICTED\|INSTALL_CANCELED_BY_USER" &&
    falhou "O celular não deixou instalar pelo cabo. Em Xiaomi, Redmi e Poco ligue também \"Instalar via USB\" nas Opções do desenvolvedor e rode de novo."
  falhou "Não consegui instalar: $(printf '%s' "$SAIDA" | tail -1)"
fi
"$ADB" -s "$SERIAL" shell am start -n "$PKG/com.example.callresponder.MainActivity" >/dev/null 2>&1
if [ "${RA_MANTER_DEPURACAO:-0}" != 1 ]; then
  "$ADB" -s "$SERIAL" shell settings put global adb_enabled 0 >/dev/null 2>&1
  "$ADB" kill-server >/dev/null 2>&1
fi
diga ""
diga "${B}${G}Pronto! O Retorno Automático está instalado e aberto no celular.${N}"
diga "Pode tirar o cabo. Desligamos a Depuração USB para você."
diga "Agora é só seguir as telas do app no celular."
diga ""
}
principal < /dev/null
