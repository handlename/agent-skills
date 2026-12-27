#!/usr/bin/env bash
# Validate a mermaid file with mermaid.parse() on the vendored mermaid.js.
#
# Usage: validate.sh <file.mmd>
# Exit:  0 = parses, 1 = parse error (printed to stdout), 2 = could not validate (reason on stderr)
set -u

fail() { echo "$*" >&2; exit 2; }

[ $# -eq 1 ] && [ -r "$1" ] || fail "usage: validate.sh <readable mermaid file>"
command -v node >/dev/null && command -v npx >/dev/null || fail "node and npx are required"

vendor="$(cd "$(dirname "${BASH_SOURCE[0]}")/../vendor" && pwd)" || fail "vendor directory not found"
# GNU base64 wraps at 76 columns, and a newline would break the JavaScript string below.
b64="$(base64 < "$1" | tr -d '\n')"

work="$(mktemp -d)" || fail "could not create a temporary directory"
session="draw-mermaid-$$"
server=""
pw() { npx -y @playwright/cli -s="$session" "$@"; }
cleanup() {
  pw close >/dev/null 2>&1
  [ -n "$server" ] && kill "$server" 2>/dev/null
  cd / && rm -rf "$work"
}
trap cleanup EXIT
# playwright-cli writes .playwright-cli/ into the current directory.
cd "$work" || fail "could not enter $work"

# playwright-cli blocks file:, so serve the validator on localhost.
node -e '
const http = require("http"), fs = require("fs"), path = require("path");
const dir = process.argv[1];
const server = http.createServer((req, res) => {
  fs.readFile(path.join(dir, path.basename(req.url)), (err, body) => {
    res.writeHead(err ? 404 : 200, { "content-type": req.url.endsWith(".js") ? "text/javascript" : "text/html" });
    res.end(err ? "" : body);
  });
}).listen(0, "127.0.0.1", () => console.log(server.address().port));
' "$vendor" > port 2> server.log &
server=$!
disown "$server"
for _ in $(seq 50); do [ -s port ] && break; sleep 0.1; done
[ -s port ] || fail "could not start the local server: $(cat server.log)"

pw open "http://127.0.0.1:$(cat port)/validate.html" > open.log 2>&1 \
  || fail "could not open the validator with @playwright/cli: $(tail -3 open.log)"
result="$(pw --raw eval "async () => await window.__validateMermaid('$b64')" 2>&1)"

if grep -q '^  "ok": true' <<< "$result"; then
  exit 0
elif grep -q '^  "ok": false' <<< "$result"; then
  echo "$result"
  exit 1
fi
fail "unexpected validator output: $result"
