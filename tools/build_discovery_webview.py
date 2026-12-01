"""Build the optional native website host; no application/tool installation.

Uses an existing LLVM-MinGW compiler. --fetch-sdk explicitly retrieves the
pinned Microsoft SDK into ignored output/, checking its package digest.
Only the native header and x64 loader are extracted; no .NET dependencies.
"""
from pathlib import Path
import argparse
import hashlib
import io
import os
import re
import shutil
import subprocess
import urllib.request
import uuid
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SDK = ROOT / "output/webview2-sdk"
VERSION = "1.0.2903.40"
SHA256 = "ef128016dd1e51c59178c827ed5b8aa3322c57afa8675d930f8109505542ad74"
URL = f"https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/{VERSION}/microsoft.web.webview2.{VERSION}.nupkg"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fetch-sdk", action="store_true")
    parser.add_argument("--compiler", default=os.environ.get("HYBRID_CLANG", ""))
    parser.add_argument("--output-dir", type=Path, default=SDK, help="Separate ignored build folder, useful while an earlier host is running")
    args = parser.parse_args()
    SDK.mkdir(parents=True, exist_ok=True)
    if args.fetch_sdk:
        with urllib.request.urlopen(URL, timeout=30) as response:
            data = response.read(20_000_001)
        if len(data) > 20_000_000 or hashlib.sha256(data).hexdigest() != SHA256:
            raise RuntimeError("Pinned Microsoft SDK package digest/size mismatch")
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            for member in ("build/native/include/WebView2.h", "build/native/x64/WebView2Loader.dll"):
                (SDK / Path(member).name).write_bytes(archive.read(member))
            for member in archive.namelist():
                if Path(member).name.lower() in ("license.txt", "license.md", "thirdpartynotices.txt"):
                    (SDK / Path(member).name).write_bytes(archive.read(member))
    header = SDK / "WebView2.h"
    if not header.is_file() or not (SDK / "WebView2Loader.dll").is_file():
        parser.error("Native SDK missing; use --fetch-sdk to retrieve the pinned Microsoft package explicitly")
    # Microsoft headers omit compiler UUID traits for MinGW. Generate only IID
    # constants from the pinned header, instead of maintaining hand-copied GUIDs.
    traits = ["// Generated from pinned Microsoft WebView2.h; do not edit.",
              "template<class T> const IID& interface_id();"]
    names = set(re.findall(r"(?:callback|interface_id)<(ICoreWebView2\w+)",
                           (ROOT / "tools/discovery_webview_host.cpp").read_text()))
    definitions = dict((name, ident) for ident, name in re.findall(
        r'MIDL_INTERFACE\("([0-9a-fA-F-]+)"\)\s*(\w+)\s*:', header.read_text()))
    for name in sorted(names):
        value = uuid.UUID(definitions[name])
        fields = value.fields
        tail = value.bytes[8:]
        init = ",".join(f"0x{x:02x}" for x in tail)
        traits.append(f"template<> inline const IID& interface_id<{name}>() {{ static const IID id = "
                      f"{{0x{fields[0]:08x},0x{fields[1]:04x},0x{fields[2]:04x},{{{init}}}}}; return id; }}")
    (SDK / "webview_guids.h").write_text("\n".join(traits) + "\n")
    compiler = args.compiler or shutil.which("x86_64-w64-mingw32-clang++")
    existing = Path("C:/a/tools/llvm-mingw-20260324-msvcrt-x86_64/bin/x86_64-w64-mingw32-clang++.exe")
    if not compiler and existing.is_file():
        compiler = str(existing)
    if not compiler:
        parser.error("An existing LLVM-MinGW compiler is required; no compiler is installed automatically")
    target = args.output_dir.resolve()
    if not target.is_relative_to((ROOT / "output").resolve()):
        parser.error("Keep generated browser builds inside this checkout's output folder")
    target.mkdir(parents=True, exist_ok=True)
    if target != SDK.resolve():
        for name in ("WebView2Loader.dll", "LICENSE.txt"):
            if (SDK / name).is_file(): shutil.copyfile(SDK / name, target / name)
    command = [compiler, str(ROOT / "tools/discovery_webview_host.cpp"), "-I", str(SDK),
               "-std=c++17", "-fms-extensions", "-municode", "-mwindows", "-static",
               "-lws2_32", "-lole32", "-luuid", "-lshell32", "-luser32", "-lshlwapi",
               "-o", str(target / "has_webview_host.exe")]
    subprocess.run(command, check=True, cwd=ROOT)
    print("Built optional native website host:", target / "has_webview_host.exe")
    print("Reuses the installed WebView2 Runtime. No application or tool was installed.")


if __name__ == "__main__":
    main()
