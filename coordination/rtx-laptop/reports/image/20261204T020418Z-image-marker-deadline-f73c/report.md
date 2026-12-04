# Marker deadline sidecar successor

- Worker: 03-image
- Run: `20261204T020418Z-image-marker-deadline-f73c`
- Scope: source and CPU fixtures. No GPU work or real runtime profile marker.

The [original sidecar source](https://github.com/abanoy/studio-3d-2d/blob/b112304af7b82d636f39c01977a10f9af1b8c533/coordination/rtx-laptop/reports/image/20261204T013736Z-image-sidecar-f73c/sidecar.py.txt) remains SHA-256 `c9ae6e0d034eb28f64c5f20d97dc2990276b333d326cddec38a1d056b7b7c40d`. The original CPU receipt and fixture are preserved.

| Deliverable | SHA-256 |
| --- | --- |
| [Successor source](https://github.com/abanoy/studio-3d-2d/blob/c4dc15c0d19d49eb25fc2733f4be43f9cbd7a2aa/coordination/rtx-laptop/reports/image/20261204T020418Z-image-marker-deadline-f73c/sidecar_marker_deadline.py.txt) | `80036ec691640f6f830ce4fb1714a6498ccbc577e72742f4873b8ae067c77a9e` |
| [Focused fixture](https://github.com/abanoy/studio-3d-2d/blob/0f2bd3013b4a339411588a77c6ec30b5ca20239a/coordination/rtx-laptop/reports/image/20261204T020418Z-image-marker-deadline-f73c/test_marker_deadline.py.txt) | `1bbd4ec9144a61a11fb237db93c669699bafaefd6f16a8eeb2bab30d51932f67` |

[Incremental source diff](https://github.com/abanoy/studio-3d-2d/blob/66eab747d5667e76bdfc6aa9e77630d335a6e536/coordination/rtx-laptop/reports/image/20261204T020418Z-image-marker-deadline-f73c/incremental-diff.txt)

The marker path performs the final binding and stale-file checks before sampling the same monotonic elapsed clock used by the scheduler. The last pre-create sample refuses values greater than slot +2 seconds before attempting exclusive creation. The result reports elapsed before and after the OS call. An observed overrun makes the collection unconfirmed, suppresses the next slot and preserves any marker created. Timing fields describe the observer's samples. They cannot prove when Windows created the file on disk. The source keeps default observation, the original binding checks and all existing slots, result deadlines and collection limits.

## CPU receipt

On Windows build 26100 with x64 Python 3.10.1 and psutil 5.9.5, three focused cases passed in 0.014 s. Delayed final validation at 32.001 s made no marker and no collection call. A last check and create return at 32.000 s produced exactly one marker. An OS-call double that returned at 32.003 s left the marker in place with an unconfirmed result and no collection call. Both late scenarios stopped before slot two. All marker writes were confined to disposable test directories. Copy the immutable source and fixture to `sidecar_marker_deadline.py` and `test_marker_deadline.py` in one directory and run `python -B test_marker_deadline.py`.

The original nine tests were rerun unchanged against the original and passed. A separate in-memory replay of those nine cases against the successor also passed after adapting only the import and the internal `issue` signature. These are local CPU results. The successor has not been run against the assigned laptop runtime.

## Package dependency

After explicit source review, the binder package would switch its observer path to `sidecar_marker_deadline.py` and its expected observer code digest to the successor hash above, including the binding JSON `sidecar_sha256` value and package manifest. The CLI is compatible with the original observer. The binder must consume `marker_before_s` and `marker_after_s` as evidence fields, including a null after value for refusal before create. No binder edits, package build, environment changes or GPU grant are included.
