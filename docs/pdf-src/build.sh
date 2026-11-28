#!/usr/bin/env bash
# Rebuilds docs/design.pdf, docs/report.pdf and docs/slides.pdf from the HTML
# sources in this folder. Needs Google Chrome (or Chromium) and Node.js; the
# Mermaid library is installed into a temporary folder, never committed.
#   bash docs/pdf-src/build.sh            # all documents
#   bash docs/pdf-src/build.sh design     # one document
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
CHROME="$(command -v google-chrome || command -v chromium || command -v chromium-browser)"
if [ ! -f "$HERE/mermaid.min.js" ]; then
  TMP="$(mktemp -d)"
  (cd "$TMP" && npm pack --silent mermaid@11.4.1 >/dev/null && tar -xzf mermaid-11.4.1.tgz)
  cp "$TMP/package/dist/mermaid.min.js" "$HERE/mermaid.min.js"
  rm -rf "$TMP"
fi
DOCS="${1:-design report slides}"
for doc in $DOCS; do
  src="$HERE/$doc.html"
  tmp="$HERE/.$doc.render.html"
  # 1. Render the Mermaid diagrams into inline SVG.
  INIT='mermaid.initialize({startOnLoad:false,theme:"base",securityLevel:"strict",fontFamily:"Poppins, Noto Sans, sans-serif",themeVariables:{primaryColor:"#FCE7F0",primaryBorderColor:"#C2185B",primaryTextColor:"#17131A",secondaryColor:"#F3E5F5",tertiaryColor:"#FFF7FA",lineColor:"#B016B0",clusterBkg:"#FFF7FA",clusterBorder:"#B016B0",actorBkg:"#FCE7F0",actorBorder:"#C2185B",signalColor:"#B016B0",noteBkgColor:"#F3E5F5",noteBorderColor:"#B016B0",fontFamily:"Poppins, Noto Sans, sans-serif"}})' python3 -c 'import os,sys; s=open(sys.argv[1]).read(); inj="<script src=\"mermaid.min.js\"></script><script>"+os.environ["INIT"]+";mermaid.run().then(()=>document.body.dataset.ready=\"1\");</script></body>"; open(sys.argv[2],"w").write(s.replace("</body>",inj))' "$src" "$tmp.in.html"
  "$CHROME" --headless=new --disable-gpu --allow-file-access-from-files --virtual-time-budget=20000 --dump-dom "file://$tmp.in.html" 2>/dev/null \
    | sed -E 's#<script[^>]*>[^<]*</script>##g' > "$tmp"
  grep -q 'data-ready="1"' "$tmp" || { echo "Mermaid did not finish for $doc"; exit 1; }
  # 2. Print to PDF.
  "$CHROME" --headless=new --disable-gpu --allow-file-access-from-files --no-pdf-header-footer \
    --print-to-pdf="$HERE/../$doc.pdf" "file://$tmp" 2>/dev/null
  rm -f "$tmp" "$tmp.in.html"
  echo "docs/$doc.pdf: $(pdfinfo "$HERE/../$doc.pdf" 2>/dev/null | awk '/^Pages/{print $2}') pages"
done
