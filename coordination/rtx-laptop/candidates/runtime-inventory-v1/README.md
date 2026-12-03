# Full runtime file inventory verifier candidate v1

NEW, CPU/file-only review module; **not integrated** with the original launcher, helper, Main or any portable package. It loads no runtime code and writes no runtime files. The only native interface is Windows kernel32 file-handle inspection/read operations.

## Fixed inputs and invocation

The supplied 21,610-byte runtime-files-129.json describes all 129 non-directory members (604,479,154 uncompressed bytes) of the existing official OpenRemix archive SHA256 `8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29`. It includes non-DLL plugin/config/shader/debug/notice payloads, not just 55 DLLs.

Independent raw manifest SHA256 is embedded in verify_runtime_files.py:
`cbbf256056ca9f65af8f4c47d8166ac3e07c5034ab5a92a17c72b62577279e30`.

Example, using an existing Python executable:
`python -B verify_runtime_files.py --runtime "D:/owned/fresh/runtime"`

This command never starts the helper or renderer. Exit0 means exact file inventory/hash success, exit3 means a completed mismatch report, exit2 means inspection was refused. The CLI has no option to replace the digest anchor or relax inventory admission. The internal parser accepts an explicit test anchor/count for small isolated fixtures; consumers must use the pinned CLI/default boundary, not untrusted caller-controlled anchors.

Manifest authoring script make_manifest.py is separate and must not be called by the verifier or automatically used to trust local runtime files. It reads the existing archive and independently checks the fixed archive SHA before deriving the manifest. Source, manifest and evidence SHA256 values are recorded in cpu-evidence.json.

## Controls

- Bounded raw manifest read (64KiB), SHA before JSON, duplicate JSON key refusal, exact schema/count, Windows-safe ASCII relative paths, casefold uniqueness, no ADS/drive/UNC/dot/reserved-device/trailing-dot-or-space aliases, no file/directory conflicts.
- 128MiB per file, 768MiB total, 512 enumerated filesystem entries per scan, 16 path levels, bounded names and ordinary absolute local drive root only. 120-second inspection deadline, checked in scans and every 1MiB hash read; a blocked OS call is not forcibly interrupted.
- ALL reparse attributes refused, including root and ancestors. No symlink/junction traversal is intentionally admitted. Hardlinked/nonregular files are refused. Windows CreateFile opens the final component with OPEN_REPARSE_POINT; handle attributes and canonical final path are validated **before ReadFile**, so parent-junction redirection is not treated as a valid in-root read.
- Root ancestors and inspected directories are held without delete sharing; file handles deny other write/delete opens and remain held through the check. Opened path aliases or inaccessible final-path metadata are refused, never downgraded to weaker checks.
- Exact missing/extra file lists, size/hash changes and extra directories; no ignored generated output within the runtime root. A second inventory/metadata scan refuses observed mutation. JSON reports go to stdout only.

A hash comparison against a known archive is not approval of the code or licenses inside it.

## Evidence and limitations

Actual checks ran on Windows x64 Python3.13.1. Ten isolated fixture tests passed. They cover safe-path/schema/anchor refusal, aggregate budgets, non-DLL missing/changed files, extra dummy files/directories, real Windows hardlinks and a real Windows directory junction, deadline, write-sharing refusal/handle release and a simulated concurrent addition. The junction's target was an owned directory inside the temporary fixture; no private/outside asset was read. Arbitrary junction tag variants, malicious concurrent filesystem stress and network/UNC filesystems were not qualified.

Actual existing runtime root inspection returned exit0:129 hashed files /604,479,154 bytes; missing/extra/changed/extra-directories all empty. This read already-downloaded files only, no DLL initialization. An initial restricted-process check received Windows access denied while querying the canonical handle path and safely refused; the approved file-only Windows API execution passed. In restricted environments the verifier may remain unavailable. No silent fallback or instructions for changing machine security settings.

This is point-in-time observation, **not an immutable filesystem snapshot**: directory child additions cannot be frozen by these handle share modes, scans are not atomic, and concurrent mutations can potentially evade finite observations. Handles are closed before a future launcher could load files. Thus later code loading needs its own reviewed staging/admission boundary; this verifier does not guarantee future loader bytes, loaded dependencies outside this root, search-path safety, environment isolation, GPU support, active pathtrace, image correctness or licensing compliance. No live adversarial-race guarantee is made.

Python3.10-compatible syntax/APIs were chosen, but this candidate was executed only with3.13.1 here. No laptop run was requested.

## Ownership / terms

Original isolated HAS verifier/test code is provided under the existing HAS MIT terms; retain the project's supplied HAS-MIT notice when incorporating it. The inventory lists third-party files but contains no DLL/game payload; their individual notices/terms remain applicable. This candidate neither changes existing licenses nor grants rights to redistribute runtime binaries. Main shared names and launcher integration remain unreserved.

