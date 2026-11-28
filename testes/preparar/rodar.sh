#!/bin/sh
# Teste do instalacao/preparar-cds.sh: monta pastas de CD como as que alguém copiaria para a jukebox e confere o que
# o script cria. Precisa de ffmpeg (e ffprobe); com o ImageMagick testa também a capa com o nome.
set -e
AQUI=$(cd "$(dirname "$0")" && pwd)
SCRIPT=$AQUI/../../instalacao/preparar-cds.sh
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
M=$T/musicas
mkdir -p "$M" "$T/juke"
FALHAS=0
confere() { if eval "$2"; then echo "ok   $1"; else echo "FALHOU $1"; FALHAS=$((FALHAS + 1)); fi; }
tom() { ffmpeg -loglevel error -y -f lavfi -i "sine=frequency=440:duration=1" "$@"; }
lado() { ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$1"; }

# 1. CD pronto de outra máquina: dá o nome do ritmo que já existe
mkdir "$M/ALCEU VALENCA - AO VIVO"
tom "$M/ALCEU VALENCA - AO VIVO/01 - ANUNCIACAO.mp3"
echo "MP - MPB" > "$M/ALCEU VALENCA - AO VIVO/genero.txt"
echo antiga > "$M/ALCEU VALENCA - AO VIVO/capa.jpg"; echo antiga > "$M/ALCEU VALENCA - AO VIVO/capapequena.jpg"

# 2. pasta copiada com gênero "MPB" e capa embutida na música
mkdir "$M/DJAVAN - LUZ"
ffmpeg -loglevel error -y -f lavfi -i "color=c=red:s=600x400" -frames:v 1 "$T/arte.jpg"
ffmpeg -loglevel error -y -f lavfi -i "sine=frequency=440:duration=1" -i "$T/arte.jpg" -map 0:a -map 1:v \
  -c:v mjpeg -disposition:v attached_pic -id3v2_version 3 -metadata genre="mpb" "$M/DJAVAN - LUZ/samurai.mp3"

# 3. gênero novo ("Forró", com acento) e imagem solta em .png
mkdir "$M/FALAMANSA - AO VIVO"
tom -metadata genre="Forró" "$M/FALAMANSA - AO VIVO/xote.mp3"
ffmpeg -loglevel error -y -f lavfi -i "color=c=green:s=300x500" -frames:v 1 "$M/FALAMANSA - AO VIVO/frente.png"

# 4. sem gênero e sem imagem nenhuma
mkdir "$M/COLETANEA - FESTA"
tom "$M/COLETANEA - FESTA/faixa.mp3"

# 5. gênero em código antigo do ID3: "(17)" é Rock
mkdir "$M/ANTIGO - CD"
tom -metadata genre="(17)" "$M/ANTIGO - CD/a.mp3"

# 6. pasta sem músicas: não é CD
mkdir "$M/FOTOS"; echo x > "$M/FOTOS/leia.txt"

MUSICAS=$M JUKE=$T/juke sh "$SCRIPT"

confere "CD pronto fica como estava" '[ "$(cat "$M/ALCEU VALENCA - AO VIVO/capa.jpg")" = antiga ] && [ "$(cat "$M/ALCEU VALENCA - AO VIVO/genero.txt")" = "MP - MPB" ]'
confere "gênero mpb usa o ritmo que já existe (MP - MPB)" '[ "$(cat "$M/DJAVAN - LUZ/genero.txt")" = "MP - MPB" ]'
confere "capa embutida vira capa.jpg 400x400" '[ "$(lado "$M/DJAVAN - LUZ/capa.jpg")" = "400,400" ]'
confere "capapequena.jpg 200x200" '[ "$(lado "$M/DJAVAN - LUZ/capapequena.jpg")" = "200,200" ]'
confere "gênero novo vira ritmo em maiúsculas sem acento (FORRO)" '[ "$(cat "$M/FALAMANSA - AO VIVO/genero.txt")" = "FORRO" ]'
confere "imagem .png solta vira as capas" '[ "$(lado "$M/FALAMANSA - AO VIVO/capa.jpg")" = "400,400" ] && [ "$(lado "$M/FALAMANSA - AO VIVO/capapequena.jpg")" = "200,200" ]'
confere "sem gênero cai em DIVERSOS" '[ "$(cat "$M/COLETANEA - FESTA/genero.txt")" = "DIVERSOS" ]'
confere "sem imagem ganha capa feita na hora" '[ "$(lado "$M/COLETANEA - FESTA/capa.jpg")" = "400,400" ] && [ "$(lado "$M/COLETANEA - FESTA/capapequena.jpg")" = "200,200" ]'
confere "gênero em código do ID3 vira o nome (ROCK)" '[ "$(cat "$M/ANTIGO - CD/genero.txt")" = "ROCK" ]'
confere "pasta sem músicas não é mexida" '[ ! -e "$M/FOTOS/genero.txt" ] && [ ! -e "$M/FOTOS/capa.jpg" ]'
confere "as músicas não mudam de nome" '[ -f "$M/DJAVAN - LUZ/samurai.mp3" ]'

# rodar de novo não muda nada
ANTES=$(cd "$M" && find . -type f -exec md5sum {} + | sort | md5sum)
MUSICAS=$M JUKE=$T/juke sh "$SCRIPT"
confere "rodar de novo não muda nada" '[ "$ANTES" = "$(cd "$M" && find . -type f -exec md5sum {} + | sort | md5sum)" ]'

# pasta só de leitura: não para e registra
mkdir "$M/SO LEITURA - CD"; tom "$M/SO LEITURA - CD/a.mp3"; chmod 555 "$M/SO LEITURA - CD"
if [ "$(id -u)" != 0 ]; then
  MUSICAS=$M JUKE=$T/juke sh "$SCRIPT"
  confere "pasta só de leitura é registrada e pulada" 'grep -q "SO LEITURA - CD: pasta só de leitura" "$T/juke/log-preparar-cds.txt"'
fi
chmod 755 "$M/SO LEITURA - CD"

[ "$FALHAS" = 0 ] && echo "preparar-cds: tudo certo" || { echo "preparar-cds: $FALHAS falha(s)"; cat "$T/juke/log-preparar-cds.txt"; exit 1; }
