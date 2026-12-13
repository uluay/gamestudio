#!/usr/bin/env python3
"""Racon web derlemesini artifact olarak yayinlanabilir klasore paketler.

Godot web cikisi index.wasm (~38 MB) ve index.pck uretir. Artifact sunucusu .pck
uzantisini sunmaz ve dosya basina 32 MiB sinir koyar. Bu betik ikisini de
gzip + base64 metin (.txt) yapar ve index.html'e bu dosyalari tarayicida acan
kucuk bir fetch katmani ekler.

Kullanim:
    godot --headless --path . --export-release "Web" build/web/index.html
    python3 tools/web-export/package_web.py build/web build/web-artifact
"""
import base64
import gzip
import json
import re
import shutil
import sys
from pathlib import Path

SEARCH_META = (
    '<meta name="claude:search" content="Racon: Mahalle Senin mi? is a Turkish neighbourhood board game '
    'played in the browser against computer opponents. Players roll two dice around a 32-square board, buy '
    'streets, pay rent or launch Kültür Şoku card attacks, and win by owning a whole region as its Agha. '
    'It looks like a Monopoly-style property board with a dark side panel, dice in the centre and an event log.">'
)

SHIM = """<script>
// Artifact sunucusu .wasm (32 MiB ustu) ve .pck dosyalarini dogrudan veremez:
// ikisi de gzip + base64 metin olarak gonderilir ve burada acilir.
{
	const nativeFetch = window.fetch.bind(window);
	const packed = {'index.wasm': ['index.wasm.gz.b64.txt', 'application/wasm'], 'index.pck': ['index.pck.gz.b64.txt', 'application/octet-stream']};
	async function unpack(file) {
		const res = await nativeFetch(file);
		const text = (await res.text()).trim();
		const bin = atob(text);
		const bytes = new Uint8Array(bin.length);
		for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
		const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
		return new Uint8Array(await new Response(stream).arrayBuffer());
	}
	window.fetch = async (input, init) => {
		const url = typeof input === 'string' ? input : input.url;
		const name = url.split('?')[0].split('/').pop();
		if (!(name in packed)) return nativeFetch(input, init);
		const [file, type] = packed[name];
		const buf = await unpack(file);
		return new Response(buf, {status: 200, headers: {'Content-Type': type, 'Content-Length': String(buf.length)}});
	};
}
		</script>
		<script src="index.js"></script>"""

COPY = ["index.js", "index.audio.worklet.js", "index.audio.position.worklet.js",
        "index.png", "index.icon.png", "index.apple-touch-icon.png"]


def pack(src: Path, dst: Path, name: str) -> None:
    data = gzip.compress((src / name).read_bytes(), compresslevel=9, mtime=0)
    (dst / f"{name}.gz.b64.txt").write_text(base64.b64encode(data).decode("ascii"))


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    dst.mkdir(parents=True, exist_ok=True)
    for name in COPY:
        shutil.copy2(src / name, dst / name)
    pack(src, dst, "index.wasm")
    pack(src, dst, "index.pck")
    html = (src / "index.html").read_text(encoding="utf-8")
    html = html.replace('<html lang="en">', '<html lang="tr">')
    html = re.sub(r"(<title>[^<]*</title>)", lambda m: m.group(1) + "\n\t\t" + SEARCH_META, html, count=1)
    if '<script src="index.js"></script>' not in html:
        print("index.html beklenen bicimde degil", file=sys.stderr)
        return 1
    html = html.replace('<script src="index.js"></script>', SHIM, 1)
    (dst / "index.html").write_text(html, encoding="utf-8")
    sizes = {p.name: p.stat().st_size for p in sorted(dst.iterdir())}
    print(json.dumps(sizes, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
