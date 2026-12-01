"""Real WebView2 rendering/input checks; always uses run.command's private desktop.

The default fixture is original local HTML, not scraped site content. --live also
opens SFMLab normally and records its visible title/URL without solving checks.
"""
from pathlib import Path
import argparse
import http.server
import json
import os
import subprocess
import sys
import threading
import time

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import run


class Pages(http.server.BaseHTTPRequestHandler):
    requests = []
    def do_GET(self):
        self.requests.append(self.path)
        if self.path == "/download":
            data = b"original fixture - not a model"
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Disposition", 'attachment; filename="blocked-model.glb"')
        else:
            if self.path == "/slow":
                time.sleep(3)
            title = "Original model 日本語" if self.path == "/model" else "Original catalogue"
            data = (f'<!doctype html><meta charset="utf-8"><title>{title}</title>'
                    '<style>body{margin:0;background:#12263b;color:white;font:20px sans-serif}'
                    'header{height:50px;background:#214c68}a{display:block;height:60px;padding-left:20px;line-height:60px;color:white}'
                    '</style><header>Original browser test page</header><a href="/model">Open original model page</a>'
                    '<p>This is original local test content. No model file or login.</p>').encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        try:
            self.wfile.write(data)
        except (BrokenPipeError, ConnectionResetError):
            pass
    def log_message(self, *_):
        pass


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true")
    args = parser.parse_args()
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Pages)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    env = os.environ.copy()
    env["HYBRID_WEBVIEW_FIXTURE"] = f"http://127.0.0.1:{server.server_port}"
    env["HYBRID_WEBVIEW_LIVE"] = "1" if args.live else "0"
    env["HYBRID_WEBVIEW_TEST_PYTHON"] = sys.executable
    report = ROOT / "output/asset-discovery-webview-native.json"
    report.unlink(missing_ok=True)
    command = run.command("tests/asset_discovery_webview_native.gd", headless=False)
    print("Private WebView2 job receipt:", command[command.index("--receipt") + 1], flush=True)
    try:
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True,
                                encoding="utf-8", errors="replace", timeout=150)
    finally:
        server.shutdown(); server.server_close()
    print(result.stdout); print(result.stderr, file=sys.stderr)
    if not report.is_file():
        print("No fresh native WebView2 report", file=sys.stderr); return 1
    data = json.loads(report.read_text(encoding="utf-8"))
    data["local_fixture_requests"] = Pages.requests
    report.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(data, ensure_ascii=False, indent=2))
    log = ROOT / "output/asset_discovery_webview_native-engine.log"
    diagnostics = log.read_text(encoding="utf-8") if log.is_file() else ""
    return int(bool(result.returncode or data["failures"] or data["checks"] < 15 or
                    any(item in diagnostics for item in ["SCRIPT ERROR", "ERROR:", "ObjectDB instances leaked", "resources still in use"])))


if __name__ == "__main__":
    raise SystemExit(main())
