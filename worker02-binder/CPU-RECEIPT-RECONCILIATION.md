# Worker 02 observer reconciliation CPU receipt

- Base publication `ff02f066b8e3b311d747fc6edbf4fe6ae988dbff`. Deadline observer filename and SHA-256 remain `sidecar_marker_deadline.py` and `80036ec691640f6f830ce4fb1714a6498ccbc577e72742f4873b8ae067c77a9e`.
- Windows x64 Python 3.10.1 with psutil 5.9.5. Observer executable SHA-256 `8eaa62b6ca393ac1b8651b39f51de8e8bf8d22aca2627222d078e1c98ed875ad`. Native psutil module SHA-256 `67c17558b635d6027ddbb781ea4e79fc0618bbec7485bd6d84b0ebcd9ef6a478`.
- `python -B -m unittest -v`: 13 passed. New CPU doubles covered an observer timeout followed by launcher terminal with the observer still unconfirmed, observer reap after timeout, observer success with launcher refusal, and both terminal exits zero. An initial run had one fixture indexing the old receipt tail; the fixture now checks the unbound record before the final summary.
- A harmless Python child ran `pass`, exited 0, and supplied a positive creation FILETIME read from the owned Windows process handle after terminal wait. No process lookup by PID was used in this check.
- The assigned-laptop dry receipt remains pending. Worker 02 cannot verify the exact approved renderer Python 3.15.2 path and hash in this workspace. The prior local dry smoke used a renderer identity placeholder and its receipt remains separate.
- No renderer, helper, observer CLI or runtime DLL was launched. No real profile marker was created. No cleanup was inferred for the renderer tree.
