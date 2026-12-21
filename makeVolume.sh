#!/usr/bin/env bash
# Pipeline (see README.md). For source Roman-de-Pelyarmenus.xml:
#   Roman-de-Pelyarmenus.xml
#     -> convertQuotes.xsl  -> quoted.xml
#     -> toSimple.xsl       -> simple.xml
#     -> simpleToLatex.xsl  -> volume.tex
#     -> xelatex squelette.tex -> Roman-de-Pelyarmenus.YYYY-MM-DD.pdf
#
# One-line lemmas that cross a page are pushed onto the next page.
#   ./makeVolume.sh [--lempush|--no-lempush] [source.xml]
# --lempush is the default. --no-lempush runs the ordinary four XeLaTeX passes.
# Development fixture (lowered index thresholds, a few pages):
#   ./makeVolume.sh --no-lempush fixtures/pelyarmenus-dev.xml
#
# The stylesheets are XSLT 2.0, so this uses Saxon-HE (Java).
# oXygen's Saxon-HE is picked up automatically. Override with SAXON_JAR=/path/to/Saxon-HE.jar

set -euo pipefail

cd "$(cd "$(dirname "$0")" && pwd)"

LEMPUSH=1
SOURCE=""
for arg in "$@"; do
  case "$arg" in
    --lempush) LEMPUSH=1 ;;
    --no-lempush) LEMPUSH=0 ;;
    --)
      ;;
    -*)
      echo "Unknown option: $arg" >&2
      echo "Usage: ./makeVolume.sh [--lempush|--no-lempush] [source.xml]" >&2
      exit 1
      ;;
    *)
      if [[ -n "$SOURCE" ]]; then
        echo "Unexpected extra argument: $arg" >&2
        exit 1
      fi
      SOURCE=$arg
      ;;
  esac
done
SOURCE="${SOURCE:-Roman-de-Pelyarmenus.xml}"
LATEX_PASSES=4
# Source name without .xml: Roman-de-Pelyarmenus.xml -> Roman-de-Pelyarmenus
STEM=$(basename "$SOURCE" .xml)

if [[ ! -f "$SOURCE" ]]; then
  echo "Source XML not found: $SOURCE" >&2
  exit 1
fi

for xsl in convertQuotes.xsl toSimple.xsl simpleToLatex.xsl; do
  if [[ ! -f "$xsl" ]]; then
    echo "Stylesheet not found: $xsl" >&2
    exit 1
  fi
done

if ! command -v java >/dev/null 2>&1; then
  echo "java is required to run Saxon." >&2
  exit 1
fi

if ! command -v xelatex >/dev/null 2>&1; then
  echo "xelatex is required to build squelette.tex." >&2
  exit 1
fi

find_saxon() {
  if [[ -n "${SAXON_JAR:-}" ]]; then
    if [[ -f "$SAXON_JAR" ]]; then
      printf '%s\n' "$SAXON_JAR"
      return 0
    fi
    echo "SAXON_JAR does not exist: $SAXON_JAR" >&2
    return 1
  fi

  local dir candidate
  local dirs=(
    "/Applications/Oxygen XML Editor/frameworks/dita/DITA-OT/lib/saxon"
    "$HOME/Library/jEdit/jars"
  )

  for dir in "${dirs[@]}"; do
    [[ -d "$dir" ]] || continue
    for candidate in "$dir"/Saxon-HE-*.jar "$dir"/saxon*he.jar; do
      if [[ -f "$candidate" ]]; then
        printf '%s\n' "$candidate"
        return 0
      fi
    done
  done

  if command -v saxon >/dev/null 2>&1; then
    printf 'CMD:saxon\n'
    return 0
  fi

  return 1
}

SAXON=$(find_saxon) || {
  echo "Saxon-HE was not found." >&2
  echo "Set SAXON_JAR to a Saxon-HE jar. XSLT 1.0 (xsltproc) cannot run these stylesheets." >&2
  exit 1
}

# Saxon 12 does not run with -jar alone: it needs xmlresolver beside the jar
# (oXygen keeps that jar in the parent lib directory).
saxon_classpath() {
  local jar=$1 dir parent candidate cp
  dir=$(dirname "$jar")
  parent=$(dirname "$dir")
  cp=$jar
  for candidate in "$dir"/xmlresolver-*.jar "$parent"/xmlresolver-*.jar; do
    if [[ -f "$candidate" ]]; then
      cp="$cp:$candidate"
    fi
  done
  printf '%s\n' "$cp"
}

run_xslt() {
  local input=$1 stylesheet=$2 output=$3
  # Remaining arguments are Saxon stylesheet parameters, such as index thresholds.
  shift 3
  echo "==> $stylesheet"
  echo "    $input -> $output"
  if [[ "$SAXON" == CMD:* ]]; then
    "${SAXON#CMD:}" -s:"$input" -xsl:"$stylesheet" -o:"$output" "$@"
  else
    java -Xmx2g -cp "$(saxon_classpath "$SAXON")" net.sf.saxon.Transform \
      -s:"$input" -xsl:"$stylesheet" -o:"$output" "$@"
  fi
}

QUOTED="quoted.xml"
BODY="volume.tex"
PDF="${STEM}.$(date +%Y-%m-%d).pdf"

echo "Saxon: $SAXON"
echo "Source: $SOURCE"

# The short fixture never reaches the default frequency of 40, so lower the
# thresholds and keep both index paths testable.
SEUIL_PERSONNES=40
SEUIL_LIEUX=40
if [[ "$(basename "$SOURCE")" == "pelyarmenus-dev.xml" ]]; then
  SEUIL_PERSONNES=2
  SEUIL_LIEUX=2
  echo "Index thresholds: 2 (development fixture)"
fi

run_xslt "$SOURCE" convertQuotes.xsl "$QUOTED"
run_xslt "$QUOTED" toSimple.xsl simple.xml \
  "seuilPersonnesFrequentes=${SEUIL_PERSONNES}" \
  "seuilLieuxFrequents=${SEUIL_LIEUX}"
run_xslt simple.xml simpleToLatex.xsl "$BODY"

run_xelatex() {
  xelatex -interaction=nonstopmode -halt-on-error -jobname=squelette \
    "\\def\\lempushon{${LEMPUSH}}\\input{squelette.tex}"
}

# Portable in-place edit: BSD sed needs sed -i '', GNU sed rejects that form.
sed_inplace() {
  local file=$1
  shift
  local tmp
  tmp=$(mktemp "${file}.XXXXXX")
  sed "$@" "$file" > "$tmp" && mv "$tmp" "$file"
}

echo "==> xelatex squelette.tex -> $PDF"
if [[ "$LEMPUSH" -eq 1 ]]; then
  echo "    page-break pushes: on"
  # Drop the remembered page breaks so this build rediscovers them one by one.
  rm -f squelette.lempush squelette.lempushmap
  shopt -s nullglob
  for sectionfile in squelette.[0-9] squelette.[0-9][0-9]; do
    sed_inplace "$sectionfile" '/\\led@pbnum/d'
  done
  pass=1
  prev=-1
  seen_add=0
  stable=0
  max_passes=80
  while [[ "$pass" -le "$max_passes" ]]; do
    echo "    pass $pass"
    run_xelatex
    count=0
    if [[ -f squelette.lempush ]]; then
      count=$(wc -l < squelette.lempush | tr -d ' ')
    fi
    echo "    breaks: $count"
    if [[ "$count" -gt "$prev" ]]; then
      seen_add=1
      stable=0
    elif [[ "$seen_add" -eq 1 && "$count" -eq "$prev" ]]; then
      stable=$((stable + 1))
      if [[ "$stable" -ge 2 ]]; then
        break
      fi
    elif [[ "$pass" -ge 4 && "$count" -eq 0 ]]; then
      break
    else
      stable=0
    fi
    prev=$count
    pass=$((pass + 1))
  done
else
  echo "    page-break pushes: off"
  # Earlier builds may have written forced breaks into the section files.
  shopt -s nullglob
  for sectionfile in squelette.[0-9] squelette.[0-9][0-9]; do
    sed_inplace "$sectionfile" '/\\led@pbnum/d'
  done
  pass=1
  while [[ "$pass" -le "$LATEX_PASSES" ]]; do
    echo "    pass $pass"
    run_xelatex
    pass=$((pass + 1))
  done
fi

cp squelette.pdf "$PDF"
echo "Wrote $(pwd)/$PDF"
