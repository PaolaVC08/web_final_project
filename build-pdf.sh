#!/usr/bin/env bash
# Genera docs/informe-diagnostico.pdf a partir de las 4 partes (requiere pandoc y wkhtmltopdf)
set -euo pipefail
cd "$(dirname "$0")"
pandoc portada.yaml 01-dependencias.md 02-javax.md 03-componentes.md 04-plan.md \
  --standalone --css style.css --embed-resources -o ../informe-diagnostico.html
wkhtmltopdf --enable-local-file-access --page-size Letter -T 16mm -B 16mm -L 14mm -R 14mm \
  --footer-center "[page] / [topage]" --footer-font-size 8 \
  ../informe-diagnostico.html ../informe-diagnostico.pdf
rm ../informe-diagnostico.html
