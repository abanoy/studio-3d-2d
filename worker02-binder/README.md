# Worker 02 standalone pipeline binder

This source candidate is for review. The existing renderer and observer files are inputs. The current authorization covers CPU fixtures and dry observation. A live grant remains pending.

## Static plan and approval

Use an owner-restricted local state root with no reparse paths, outside the fresh extraction. The operator reviews the directory permissions. The binder verifies path type and identity and uses exclusive file creation. The state root must persist across restarts and must be shared by every invocation attempt for the approved plan.

The static JSON plan has exactly these fields.

| Field | Value |
| --- | --- |
| portable, runtime, results, state | Absolute paths. Use the extracted RTX Lighting directory, pinned runtime directory, fresh empty results sibling of RTX Lighting, and persistent state root. |
| sidecar | Absolute path ending in `sidecar_marker_deadline.py`, with the SHA-256 recorded in binder.SIDECAR. |
| launcher_python, launcher_sha256 | Independently verified renderer Python 3.15.2 path and executable hash. |
| observer_python, observer_sha256, observer_dll_sha256 | Exact x64 Python 3.10.1 path and executable plus adjacent python310.dll hashes. |
| psutil_root, psutil_files | Actual psutil 5.9.5 package directory and mapping from relative code/native filenames to SHA-256, as returned by code_files. Include any existing package bytecode. |
| binder_sha256 | This exact binder.py SHA-256. |
| environment_sha256 | environment_hash of the reviewed environment. This hashes selected runtime, graphics loader, Python, Windows path and profile variables. Keep their values local. |

The plan pins paths and executable/dependency identities. Confirm the observed renderer Python version and architecture separately and pin its verified executable. Confirm runtime archive provenance and the exact observer imports during packaging review. Run with the reviewed local observer environment. Start Python with -B so the package inventory does not change through new bytecode writes.

Dry only, default mode:

    <observer-python> -B binder.py --plan <absolute-plan> --plan-sha256 <approved-plan-sha256>

For a possible later grant, the operator reads the immutable grant at its exact authoritative commit, checks that it remains the held grant, obtains the exact ledger bytes and independent SHA-256, checks the approved plan digest, and acknowledges the grant in the designated channel. The held ledger note expected by this candidate is exactly `pipeline-snapshot-sidecar plan-sha256=<approved-plan-sha256>`. The ledger must name worker 01 and a successor epoch and run with stop_confirmed=false. Use the exact commit/epoch/run ID as the local acknowledgment token. The coordinator must explicitly authorize the pinned binder to derive the ephemeral binding digest. The local CLI checks hashes and declared fields. Trust in the commit, ledger provenance, freshness and operator authorization comes from the separate authoritative read and acknowledgment. A locally constructed digest carries no grant.

Future CLI shape for review:

    <observer-python> -B binder.py --plan <absolute-plan> --plan-sha256 <approved-plan-sha256> --invoke --ledger <absolute-ledger> --ledger-sha256 <authoritative-ledger-sha256> --grant-commit <authoritative-commit> --ack <commit>/<epoch>/<run-id>

## Invocation and retention

The binder records an exclusive, flushed claim before launch, keyed by commit, epoch, and run. A collision or partial claim requires reconciliation. Preserve the claim, binding, observer output, and launcher evidence. The binder calls the unchanged launcher once with the original r2 bounds of 64 requested frames, 20,000 presentations and 600 seconds. It retains the launcher handle and binds a unique direct render child using process identity, executable, arguments, CWD, fresh job/profile identity, and effective environment. Discovery expires after 25 seconds and the binder refuses observer dispatch at or beyond helper age 30 seconds. File verification by the original launcher consumes part of the discovery budget. A conservative miss stays a miss.

The deadline observer controls the 30/110 second slots, two-second admission tolerance, ten-second collection deadline, 128 KiB each and 256 KiB total. It rechecks process state and suppresses the next snapshot after the first unconfirmed result. The binder does not wait for a new manual review of dynamic PIDs. It serializes the binding once and passes the digest over the approved local invocation. It does not create request markers directly. The claim JSONL has flushed phases for launcher intent/spawn, binding, observer intent/spawn, and terminal observations. The original launcher owns renderer cleanup. Binder receipts explicitly require independent owned-tree cleanup confirmation before lease release. An ambiguous spawn, timeout, interrupted receipt, or profile replacement requires manual reconciliation. Preserve files and never clear the claim to rerun.

## Live approval issues

The receipt records the observer PID and creation FILETIME obtained from its owned Windows process handle. After a 125-second observer wait timeout, the binder preserves that handle, waits for the existing launcher, and then polls and reaps the observer if terminal. If the observer is still live or its state is unconfirmed, the receipt explicitly requires reconciliation. The binder cannot transfer the handle across its own exit. Retain the PID and creation FILETIME and verify both before any subsequent individual-process reconciliation. Launcher exit does not confirm observer or helper cleanup. The binder never terminates or retries either process.

The final receipt records separate launcher and observer exit codes. Binder exit 0 requires both exits to be zero and no observer timeout. A launcher refusal therefore remains binder exit 3 even if the observer completed its report. A later observer exit 0 does not erase an earlier observer timeout. Neither exit code substitutes for the independently required render and cleanup evidence.

The separately reviewed deadline observer at source commit `c4dc15c0d19d49eb25fc2733f4be43f9cbd7a2aa` checks elapsed time after final identity and stale-file validation, immediately before the exclusive-create attempt. It records elapsed time before and after the call. A measured overrun stays unconfirmed, leaves the marker, and suppresses the next slot. The last pre-create check cannot prove the exact on-disk creation time. The binder hands off to a separate observer process, which takes its own job/profile identity baseline. The reviewed state and extraction directories must remain under single-operator control across that handoff.

Structural completeness does not attest runtime success or guarantee all trailing events were written. Collection limits do not cap the runtime's own report allocation or write. No receipt from this package qualifies GPU, HAS integration, or an active pathtrace backend.

## CPU fixtures

Run from this directory with the pinned observer command:

    <observer-python> -B -m unittest -v

Place the reviewed observer at the sibling `worker03-pipeline-sidecar/sidecar_marker_deadline.py` path for the two deadline-observer fixtures. The other fixtures double launch and process discovery. All marker files are confined to temporary fake profiles.

