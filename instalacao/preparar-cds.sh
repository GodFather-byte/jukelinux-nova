#!/bin/sh
# Prepara os CDs novos da jukebox: uma pasta de músicas copiada para /home/jkb/musicas vira um CD sozinha.
# A jukebox só mostra um CD que tenha genero.txt (o ritmo) e as duas capas; este script cria o que faltar:
#
#   genero.txt       o gênero gravado dentro da primeira música (se já existir um ritmo com esse nome nos outros CDs,
#                    usa o nome igual ao deles); sem gênero na música, "DIVERSOS"
#   capa.jpg         400x400: 1) a imagem embutida numa música; 2) uma imagem solta na pasta (.jpg, .jpeg, .png);
#   capapequena.jpg  200x200     3) uma capa feita na hora, com o nome do CD
#
# Não mexe no que já existe (um genero.txt ou uma capa que já está na pasta ficam como estão) nem nas músicas.
# A JukeLinux Nova roda este script sozinha ao abrir, antes de carregar os CDs. Também pode ser rodado à mão:
#   preparar-cds.sh            todas as pastas de /home/jkb/musicas
#   preparar-cds.sh PASTA...   só essas pastas de CD
# O que foi feito fica em /home/jkb/jukelinux/log-preparar-cds.txt.

MUSICAS=${MUSICAS:-/home/jkb/musicas}
JUKE=${JUKE:-/home/jkb/jukelinux}
LOG=${LOG:-$JUKE/log-preparar-cds.txt}
PADRAO=DIVERSOS

registra() { echo "$(date '+%d/%m/%y %H:%M') - $*" >> "$LOG" 2>/dev/null || true; }

# maiúsculas e sem acento, como os nomes da jukebox
nome_jukebox() {
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import sys, unicodedata, re
t = unicodedata.normalize("NFKD", sys.argv[1]).encode("ascii", "ignore").decode().upper()
print(re.sub(r"\s+", " ", re.sub(r"[/:*?\"<>|\\]", " ", t)).strip()[:60])' "$1" 2>/dev/null
  else
    printf '%s' "$1" | tr '[:lower:]' '[:upper:]'
  fi
}

# primeira música da pasta (mp3 ou mp4, em qualquer caixa)
primeira_musica() {
  for M in "$1"/*.[mM][pP]3 "$1"/*.[mM][pP]4; do
    [ -f "$M" ] && { printf '%s' "$M"; return 0; }
  done
  return 1
}

# o ritmo do CD: o gênero gravado na música, com o nome de um ritmo que já existe se houver um igual
ritmo_da_musica() {
  command -v ffprobe >/dev/null 2>&1 || return 0
  G=$(timeout 15 ffprobe -v error -show_entries format_tags=genre -of default=nw=1:nk=1 "$1" 2>/dev/null | head -1)
  G=$(nome_jukebox "$G")
  # gênero só com número ("(17)", "17") é o código antigo do ID3: não serve de nome
  printf '%s' "$G" | grep -q '[A-Z]' || return 0
  # um ritmo que já existe com esse nome ("SERTANEJO" acha "SE - SERTANEJO")
  if [ -n "$RITMOS" ]; then
    IGUAL=$(printf '%s\n' "$RITMOS" | awk -v g="$G" '{ n = $0; sub(/^[A-Z0-9]+ - /, "", n) } toupper($0) == g || toupper(n) == g { print; exit }')
    [ -n "$IGUAL" ] && { printf '%s' "$IGUAL"; return 0; }
  fi
  printf '%s' "$G"
}

# uma imagem quadrada de LADO pixels a partir de qualquer imagem (ou da capa embutida numa música)
quadrada() {  # origem destino lado
  timeout 30 ffmpeg -loglevel error -y -i "$1" -an -frames:v 1 \
    -vf "crop='min(iw,ih)':'min(iw,ih)',scale=$3:$3" -q:v 3 "$2" 2>/dev/null && [ -s "$2" ]
}

# capa feita na hora com o nome do CD (ARTISTA em cima, CD embaixo)
capa_com_nome() {  # nome destino lado
  ARTISTA=${1%% - *}
  DISCO=${1#* - }
  [ "$DISCO" = "$1" ] && DISCO=""
  if command -v convert >/dev/null 2>&1; then
    timeout 30 convert -size "$3x$3" gradient:'#1b2a6b-#000000' -gravity center -fill white \
      \( -size "$(( $3 * 9 / 10 ))x$(( $3 * 6 / 10 ))" -background none caption:"$ARTISTA\n$DISCO" \) \
      -composite -quality 88 "$2" 2>/dev/null && [ -s "$2" ] && return 0
  fi
  # sem o ImageMagick: capa lisa (a jukebox mostra o CD; o nome aparece na lista)
  timeout 30 ffmpeg -loglevel error -y -f lavfi -i "color=c=0x1b2a6b:s=$3x$3" -frames:v 1 "$2" 2>/dev/null && [ -s "$2" ]
}

prepara() {  # pasta do CD
  P=${1%/}
  [ -d "$P" ] || return 0
  NOME=$(basename "$P")
  # já pronto: tem o ritmo, a capa pequena e outra capa
  GRANDE=""
  for I in "$P"/*.[jJ][pP][gG]; do
    [ -f "$I" ] || continue
    case "$(basename "$I" | tr '[:upper:]' '[:lower:]')" in capapequena.jpg) ;; *) GRANDE=$I; break ;; esac
  done
  [ -f "$P/genero.txt" ] && [ -f "$P/capapequena.jpg" ] && [ -n "$GRANDE" ] && return 0

  MUSICA=$(primeira_musica "$P") || return 0   # pasta sem músicas: não é um CD
  if [ ! -w "$P" ]; then
    registra "$NOME: pasta só de leitura, não deu para criar o ritmo e as capas"
    return 0
  fi

  if [ ! -f "$P/genero.txt" ]; then
    RITMO=$(ritmo_da_musica "$MUSICA")
    [ -n "$RITMO" ] || RITMO=$PADRAO
    printf '%s\n' "$RITMO" > "$P/genero.txt" && registra "$NOME: ritmo $RITMO"
  fi

  if [ -z "$GRANDE" ]; then
    ORIGEM=""
    # 1) imagem embutida numa música (procura nas 5 primeiras)
    N=0
    for M in "$P"/*.[mM][pP]3; do
      [ -f "$M" ] || continue
      N=$((N + 1)); [ "$N" -le 5 ] || break
      if quadrada "$M" "$P/capa.jpg" 400; then ORIGEM="imagem da música"; break; fi
    done
    # 2) imagem solta na pasta
    if [ -z "$ORIGEM" ]; then
      for I in "$P"/*.[jJ][pP][eE][gG] "$P"/*.[pP][nN][gG] "$P/capapequena.jpg"; do
        [ -f "$I" ] || continue
        if quadrada "$I" "$P/capa.jpg" 400; then ORIGEM="imagem da pasta"; break; fi
      done
    fi
    # um CD só de vídeos (DVD): uma cena do primeiro vídeo
    if [ -z "$ORIGEM" ]; then
      for M in "$P"/*.[mM][pP]4; do
        [ -f "$M" ] || continue
        timeout 60 ffmpeg -loglevel error -y -ss 5 -i "$M" -an -frames:v 1 \
          -vf "crop='min(iw,ih)':'min(iw,ih)',scale=400:400" -q:v 3 "$P/capa.jpg" 2>/dev/null && [ -s "$P/capa.jpg" ] &&
          ORIGEM="cena do vídeo"
        break
      done
    fi
    # 3) capa com o nome do CD
    if [ -z "$ORIGEM" ]; then
      capa_com_nome "$NOME" "$P/capa.jpg" 400 && ORIGEM="capa com o nome"
    fi
    if [ -n "$ORIGEM" ]; then
      GRANDE=$P/capa.jpg
      registra "$NOME: capa.jpg ($ORIGEM)"
    else
      rm -f "$P/capa.jpg"
      registra "$NOME: não consegui criar a capa (falta o ffmpeg?)"
    fi
  fi

  if [ ! -f "$P/capapequena.jpg" ] && [ -n "$GRANDE" ]; then
    quadrada "$GRANDE" "$P/capapequena.jpg" 200 && registra "$NOME: capapequena.jpg" || rm -f "$P/capapequena.jpg"
  fi
}

# os ritmos que já existem nos outros CDs (para reaproveitar o nome igual)
RITMOS=$(cat "$MUSICAS"/*/genero.txt 2>/dev/null | tr -d '\r' | sed '/^[[:space:]]*$/d' | sort -u)

if [ "$#" -gt 0 ]; then
  for PASTA_CD in "$@"; do prepara "$PASTA_CD"; done
else
  [ -d "$MUSICAS" ] || exit 0
  for PASTA_CD in "$MUSICAS"/*/; do prepara "$PASTA_CD"; done
fi
exit 0
