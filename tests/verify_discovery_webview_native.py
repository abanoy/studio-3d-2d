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
import urllib.request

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
        except (BrokenPipeError, ConnectionResetError, ConnectionAbortedError):
            pass
    def log_message(self, *_):
        pass


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true")
    parser.add_argument("--viewer-only", action="store_true", help="Only the original-page startup and public viewer Play/render check")
    parser.add_argument("--navigation-only", action="store_true", help="Only popup visibility and website Search/navigation follow-up")
    parser.add_argument("--portable-only", action="store_true", help="Prepared-host auto-discovery and project-local profile cold start/reopen, original local HTML only")
    args = parser.parse_args()
    if args.viewer_only and not args.live:
        parser.error("--viewer-only requires explicit --live")
    if sum([args.viewer_only, args.navigation_only, args.portable_only]) > 1:
        parser.error("Choose one focused scope")
    if args.portable_only and args.live:
        parser.error("Portable scope uses original local content only")
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Pages)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    env = os.environ.copy()
    env["HYBRID_WEBVIEW_FIXTURE"] = f"http://127.0.0.1:{server.server_port}"
    env["HYBRID_WEBVIEW_LIVE"] = "1" if args.live else "0"
    env["HYBRID_WEBVIEW_VIEWER_ONLY"] = "1" if args.viewer_only else "0"
    env["HYBRID_WEBVIEW_NAVIGATION_ONLY"] = "1" if args.navigation_only else "0"
    env["HYBRID_WEBVIEW_PORTABLE_ONLY"] = "1" if args.portable_only else "0"
    if args.portable_only:
        env.pop("HYBRID_WEBVIEW_HOST", None)
        env.pop("HYBRID_WEBVIEW_PROFILE", None)
    if args.navigation_only:
        env["HYBRID_WEBVIEW_HOST"] = str(ROOT / "output/webview2-navigation/has_webview_host.exe")
    env["HYBRID_WEBVIEW_TEST_PYTHON"] = sys.executable
    if args.live and not args.navigation_only:
        try:
            request = urllib.request.Request("https://api.sketchfab.com/v3/search?type=models&q=cardboard%20box&count=1",
                                             headers={"Accept": "application/json", "User-Agent": "HybridAnimationStudio discovery-preview-check"})
            with urllib.request.urlopen(request, timeout=12) as response:
                metadata = json.loads(response.read(512 * 1024))
            env["HYBRID_WEBVIEW_SKETCHFAB_URL"] = metadata["results"][0]["viewerUrl"]
        except (OSError, ValueError, KeyError, IndexError) as error:
            env["HYBRID_WEBVIEW_SKETCHFAB_LIMIT"] = str(error)
    report = ROOT / "output/asset-discovery-webview-native.json"
    report.unlink(missing_ok=True)
    command = run.command("tests/asset_discovery_webview_native.gd", headless=False)
    archive = ROOT / f"output/discovery-webview-run-{time.time_ns()}"
    archive.mkdir(parents=True)
    (archive / "launch.json").write_text(json.dumps({"command": command, "live": args.live}, indent=2), encoding="utf-8")
    print("Private WebView2 job receipt:", command[command.index("--receipt") + 1], flush=True)
    try:
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True,
                                encoding="utf-8", errors="replace", timeout=150)
    finally:
        server.shutdown(); server.server_close()
    print(result.stdout); print(result.stderr, file=sys.stderr)
    (archive / "stdout.txt").write_text(result.stdout, encoding="utf-8")
    (archive / "stderr.txt").write_text(result.stderr, encoding="utf-8")
    if not report.is_file():
        print("No fresh native WebView2 report", file=sys.stderr); return 1
    data = json.loads(report.read_text(encoding="utf-8"))
    data["local_fixture_requests"] = Pages.requests
    report.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    (archive / "report.json").write_bytes(report.read_bytes())
    print(json.dumps(data, ensure_ascii=False, indent=2))
    log = ROOT / "output/asset_discovery_webview_native-engine.log"
    diagnostics = log.read_text(encoding="utf-8") if log.is_file() else ""
    (archive / "engine.log").write_text(diagnostics, encoding="utf-8")
    return int(bool(result.returncode or data["failures"] or data["checks"] < (8 if args.viewer_only else 15) or
                    any(item in diagnostics for item in ["SCRIPT ERROR", "ERROR:", "ObjectDB instances leaked", "resources still in use"])))


if __name__ == "__main__":
    raise SystemExit(main())
