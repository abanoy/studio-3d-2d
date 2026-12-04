"""Future-grant binder for the unchanged OpenRemix r2 launcher and observer."""
import argparse
import ctypes
from ctypes import wintypes
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import struct
import subprocess
import sys
import time

import psutil

SIDECAR_FILENAME = "sidecar_marker_deadline.py"
SIDECAR = "80036ec691640f6f830ce4fb1714a6498ccbc577e72742f4873b8ae067c77a9e"
ARCHIVE = "8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29"
PINS = {
    "has-openremix.exe": "d77bdf7e220e763136cfe192223a9789bf66c0ff16c5643d0c2c7b2b08b748ec",
    "launch.py": "99e7ef222acde4e4e022ddcd4837e8d89e75471d640170227eb784ea89954dfc",
    "runtime-pin.json": "21bb24909131fdde78d7d90f57397b0227d2ec5a8cddf0fce78f04601bb653b4",
    "fixtures/neutral-room.hasrtx": "3d326cba8c0b8c0a32d7bc5bd8465be150512eee71e7ff3de1ebd4f7f0524ba4",
}
AUTH = "pipeline-snapshot-sidecar"
OPT_IN = "I_ACCEPT_UNTESTED_GPU_EXECUTION"
HASH = re.compile(r"[0-9a-f]{64}")
RELEVANT = ("REMIX_", "RTX_", "VK_", "VKD3D_", "DXVK_", "PYTHON", "NGX_", "SDL_")
EXACT_ENV = {"PATH", "SYSTEMROOT", "WINDIR", "TEMP", "TMP", "LOCALAPPDATA", "APPDATA", "USERPROFILE"}


class Refused(ValueError):
    pass


def sha(data):
    return hashlib.sha256(data).hexdigest()


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024*1024), b""):
            h.update(block)
    return h.hexdigest()


def checked(value):
    path = Path(value)
    if not re.fullmatch(r"[A-Za-z]:", path.drive) or not path.is_absolute() or ".." in path.parts:
        raise Refused("expected absolute local path")
    if any(":" in part for part in path.parts[1:]):
        raise Refused("alternate data stream refused")
    for part in (*reversed(path.parents), path):
        if part.lstat().st_file_attributes & stat.FILE_ATTRIBUTE_REPARSE_POINT:
            raise Refused("reparse path refused")
    return path


def stamp(path):
    info = checked(path).stat()
    if not info.st_ino:
        raise Refused("path identity unavailable")
    return info.st_dev, info.st_ino


def pinned(path, expected):
    if not isinstance(expected, str) or not HASH.fullmatch(expected) or digest(path) != expected:
        raise Refused("file pin mismatch")


def read_json(path, pin):
    with checked(path).open("rb") as stream:
        data = stream.read(128*1024+1)
    if len(data) > 128*1024 or sha(data) != pin:
        raise Refused("JSON pin mismatch or input too large")
    return json.loads(data)


def canonical(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":")).encode("utf-8")


def environment_hash(environment, config_dir=None):
    selected = {k.upper(): v for k, v in environment.items()
                if k.upper() in EXACT_ENV or k.upper().startswith(RELEVANT)}
    if config_dir is not None:
        selected["REMIX_CONFIG_DIR"] = str(config_dir)
    return sha(canonical(selected))


def same(a, b):
    return os.path.normcase(str(a)) == os.path.normcase(str(b))


def argv_matches(actual, expected):
    return len(actual) == len(expected) and all(
        same(a, e) if isinstance(e, Path) else a == e for a, e in zip(actual, expected))


def code_files(root):
    return {p.relative_to(root).as_posix(): digest(checked(p)) for p in root.rglob("*")
            if p.suffix.lower() in (".py", ".pyd", ".dll", ".pyc")}


class Plan:
    def __init__(self, data):
        fields = set("portable runtime results state sidecar launcher_python launcher_sha256 "
                     "observer_python observer_sha256 observer_dll_sha256 psutil_root psutil_files "
                     "binder_sha256 environment_sha256".split())
        if set(data) != fields:
            raise Refused("unexpected static plan fields")
        for name in ("portable", "runtime", "results", "state", "sidecar", "launcher_python",
                     "observer_python", "psutil_root"):
            setattr(self, name, checked(data[name]))
        if not same(self.portable.parent/"results", self.results):
            raise Refused("unexpected results root")
        if (self.state == self.portable.parent or self.state in self.portable.parent.parents
                or self.portable.parent in self.state.parents):
            raise Refused("state root must be outside the extraction")
        self.data = data
        self.environment = dict(os.environ)
        if environment_hash(self.environment) != data["environment_sha256"]:
            raise Refused("relevant environment differs from reviewed digest")
        if (os.name != "nt" or struct.calcsize("P") != 8 or sys.version_info[:3] != (3,10,1)
                or psutil.__version__ != "5.9.5" or not same(sys.executable, self.observer_python)
                or not same(checked(Path(psutil.__file__).parent), self.psutil_root)
                or same(self.observer_python, self.launcher_python)):
            raise Refused("observer environment mismatch")
        pinned(self.observer_python, data["observer_sha256"])
        pinned(checked(self.observer_python.parent/"python310.dll"), data["observer_dll_sha256"])
        if code_files(self.psutil_root) != data["psutil_files"]:
            raise Refused("psutil package inventory mismatch")
        pinned(self.launcher_python, data["launcher_sha256"])
        pinned(checked(Path(__file__).absolute()), data["binder_sha256"])
        if self.sidecar.name != SIDECAR_FILENAME:
            raise Refused("deadline observer filename mismatch")
        pinned(self.sidecar, SIDECAR)
        for name, pin in PINS.items():
            pinned(checked(self.portable/name), pin)
        manifest = read_json(self.portable/"runtime-pin.json", PINS["runtime-pin.json"])
        if manifest["archive_sha256"] != ARCHIVE or len(manifest["runtime_dlls"]) != 55:
            raise Refused("runtime pin inventory mismatch")
        for name, pin in manifest["runtime_dlls"].items():
            pinned(checked(self.runtime/name), pin)
        self.path_stamps = tuple(stamp(p) for p in (self.portable, self.runtime, self.results, self.state))

    def launcher(self):
        return [self.launcher_python, self.portable/"launch.py", "--runtime-root", self.runtime,
                "--helper", self.portable/"has-openremix.exe", "--manifest",
                self.portable/"runtime-pin.json", "--scene", self.portable/"fixtures/neutral-room.hasrtx",
                "--output-root", self.results, "--frames", "64", "--timeout", "600", "--run"]

    def fresh(self):
        if tuple(stamp(p) for p in (self.portable, self.runtime, self.results, self.state)) != self.path_stamps:
            raise Refused("static plan path replaced")
        if any(self.results.iterdir()):
            raise Refused("results root is not fresh")


def authorization(ledger, commit, plan_pin, acknowledgment):
    if (not re.fullmatch(r"[0-9a-f]{40}", commit or "")
            or ledger.get("format") != "has_rtx_gpu_lock_1"
            or ledger.get("state") != "held" or ledger.get("worker_id") != "01-runtime"
            or type(ledger.get("epoch")) is not int or ledger["epoch"] <= 2
            or ledger.get("stop_confirmed") is not False
            or not re.fullmatch(r"\d{8}T\d{6}Z-runtime-[a-z0-9-]+", ledger.get("run_id") or "")
            or ledger.get("note") != f"{AUTH} plan-sha256={plan_pin}"):
        raise Refused("explicit successor grant for exact plan required")
    token = f"{commit}/{ledger['epoch']}/{ledger['run_id']}"
    if acknowledgment != token:
        raise Refused("operator grant reread and acknowledgment required")
    return dict(grant_commit=commit, epoch=ledger["epoch"], run_id=ledger["run_id"],
                worker_id="01-runtime", authorization=AUTH)


def append(stream, phase, **fields):
    stream.write(canonical(dict(phase=phase, utc_unix=time.time(), **fields))+b"\n")
    stream.flush()
    os.fsync(stream.fileno())


def observe(plan, grant, parent, parent_started, child, child_started, job):
    profile = checked(job/"profile")
    if (not same(job.parent, plan.results) or not re.fullmatch(r"job-[a-f0-9]{32}", job.name)
            or child.ppid() != parent.pid or child.create_time() != child_started
            or parent.create_time() != parent_started or not child.is_running()
            or not same(parent.exe(), plan.launcher_python)
            or not argv_matches(parent.cmdline(), plan.launcher())):
        raise Refused("launcher or helper identity differs")
    helper = plan.portable/"has-openremix.exe"
    expected = [helper, "--render", plan.portable/"fixtures/neutral-room.hasrtx", plan.runtime/"remix.dll",
                job/"image.bmp", "64", job/"cancel", OPT_IN]
    if (not same(child.exe(), helper) or not same(child.cwd(), job)
            or not argv_matches(child.cmdline(), expected)
            or environment_hash(child.environ()) != environment_hash(plan.environment, profile)):
        raise Refused("helper command, path or relevant environment differs")
    for name in ("pipelines.request", "pipelines.txt", "worker03-pipelines-30s.txt",
                 "worker03-pipelines-110s.txt"):
        if os.path.lexists(profile/name):
            raise Refused("profile already contains pipeline request or output")
    for name in ("cancel", "image.bmp", "image.bmp.json", "result.json", ".worker03-pipeline-claimed"):
        if os.path.lexists(job/name):
            raise Refused("job already has cancellation, result or observer claim")
    return dict(grant, parent_pid=parent.pid, parent_started=parent_started,
                child_pid=child.pid, child_started=child_started, portable=str(plan.portable),
                runtime=str(plan.runtime), job=str(job), python_exe=str(plan.launcher_python),
                python_sha256=plan.data["launcher_sha256"], sidecar_sha256=SIDECAR, psutil_version="5.9.5")


def bind_child(plan, grant, handle):
    # Conservative launch-relative cap also bounds discovery before any helper exists.
    discovery_deadline = time.monotonic()+25
    parent = psutil.Process(handle.pid)
    parent_started = parent.create_time()
    while time.monotonic() < discovery_deadline and handle.poll() is None:
        candidates = []
        for child in parent.children(recursive=False):
            args = child.cmdline()
            if len(args) >= 2 and args[1] == "--render":
                candidates.append(child)
        if len(candidates) > 1:
            raise Refused("multiple direct render children")
        if candidates:
            child = candidates[0]
            started = child.create_time()
            job = checked(child.cwd())
            if (job/"profile").is_dir() and (job/"helper.log").stat().st_size:
                ids = stamp(job), stamp(job/"profile")
                result = observe(plan, grant, parent, parent_started, child, started, job)
                renders = [p for p in parent.children(recursive=False) if p.cmdline()[1:2] == ["--render"]]
                if (len(renders) != 1 or renders[0].pid != child.pid
                        or renders[0].create_time() != started
                        or ids != (stamp(job), stamp(job/"profile")) or handle.poll() is not None):
                    raise Refused("live binding changed during discovery")
                if not 0 <= time.time()-started < 30:
                    raise Refused("first slot missed or child clock invalid")
                return result, started, ids
        time.sleep(.05)
    raise Refused("no unique bindable render child within discovery window")


def exclusive(path, data):
    with path.open("xb") as stream:
        stream.write(data)
        stream.flush()
        os.fsync(stream.fileno())


def observer_started_filetime(handle):
    """Read creation identity from the owned Windows process handle, not a PID lookup."""
    get_times = ctypes.WinDLL("kernel32", use_last_error=True).GetProcessTimes
    get_times.argtypes = (wintypes.HANDLE,)+(ctypes.POINTER(wintypes.FILETIME),)*4
    get_times.restype = wintypes.BOOL
    creation, exit_time, kernel, user = (wintypes.FILETIME() for _ in range(4))
    if not get_times(int(handle._handle), ctypes.byref(creation), ctypes.byref(exit_time),
                     ctypes.byref(kernel), ctypes.byref(user)):
        raise ctypes.WinError(ctypes.get_last_error())
    return (creation.dwHighDateTime << 32) | creation.dwLowDateTime


def supervise(plan, grant, plan_pin, ledger_pin, launch=subprocess.Popen, bind=bind_child):
    key = f"{grant['grant_commit']}-{grant['epoch']}-{grant['run_id']}"
    plan.fresh()
    claim = plan.state/(key+".claim.jsonl")
    # A partial receipt is still a consumed claim. No code path unlinks it.
    with claim.open("xb") as receipt:
        append(receipt, "claimed", **grant, plan_sha256=plan_pin, ledger_sha256=ledger_pin,
               binder_sha256=plan.data["binder_sha256"], sidecar_sha256=SIDECAR,
               launcher_sha256=plan.data["launcher_sha256"], observer_sha256=plan.data["observer_sha256"])
        handle = observer = None
        observer_attempted = observer_timed_out = False
        creation_filetime = observer_exit = launcher_exit = None
        interrupted = False
        try:
            plan.fresh()
            append(receipt, "launcher_spawn_intent")
            handle = launch(list(map(str, plan.launcher())), cwd=plan.portable.parent,
                            env=plan.environment)
            append(receipt, "launcher_started", launcher_pid=handle.pid)
            binding, started, ids = bind(plan, grant, handle)
            data = canonical(binding)
            path = plan.state/(key+".binding.json")
            exclusive(path, data)
            append(receipt, "binding_written", binding_sha256=sha(data),
                   launcher_started=binding["parent_started"], helper_pid=binding["child_pid"],
                   helper_started=started)
            job = Path(binding["job"])
            if ids != (stamp(job), stamp(job/"profile")):
                raise Refused("job or profile replaced before observer start")
            if not 0 <= time.time()-started < 30 or handle.poll() is not None:
                raise Refused("first slot missed or launcher already exited")
            log_path = plan.state/(key+".observer.json")
            argv = [str(plan.observer_python), "-B", str(plan.sidecar), str(path),
                    "--write-markers", "--approved-binding-sha256", sha(data)]
            with log_path.open("xb") as output:
                append(receipt, "observer_spawn_intent")
                observer_attempted = True
                observer = launch(argv, cwd=plan.state, env=plan.environment, stdout=output,
                                  stderr=subprocess.STDOUT)
                append(receipt, "observer_handle_acquired", observer_pid=observer.pid)
                creation_filetime = observer_started_filetime(observer)
                append(receipt, "observer_started", observer_pid=observer.pid,
                       creation_filetime=creation_filetime)
                try:
                    observer_exit = observer.wait(timeout=125)
                except subprocess.TimeoutExpired:
                    observer_timed_out = True
                    append(receipt, "observer_wait_timeout", observer_pid=observer.pid,
                           creation_filetime=creation_filetime)
        except (OSError, Refused, ValueError, psutil.Error, subprocess.TimeoutExpired) as exc:
            interrupted = True
            append(receipt, "refused_or_unconfirmed", reason=str(exc) if isinstance(exc, Refused)
                   else type(exc).__name__)
        finally:
            if handle is None:
                append(receipt, "launcher_unbound", reconciliation_required=True)
            else:
                # Only the original launcher owns its child and cleanup. Keep the
                # owned handle for terminal evidence without terminating it.
                try:
                    launcher_exit = handle.wait(timeout=620)
                    append(receipt, "launcher_terminal", exit=launcher_exit, cleanup_confirmation_required=True)
                except (OSError, subprocess.TimeoutExpired):
                    append(receipt, "launcher_live_or_unconfirmed", reconciliation_required=True)
            if observer is not None:
                identity = dict(observer_pid=observer.pid, creation_filetime=creation_filetime)
                try:
                    if observer_exit is None and observer.poll() is not None:
                        observer_exit = observer.wait(timeout=0)
                except (OSError, subprocess.TimeoutExpired):
                    observer_exit = None
                if observer_exit is None:
                    append(receipt, "observer_live_or_unconfirmed", **identity,
                           reconciliation_required=True, handle_survives_binder_exit=False)
                else:
                    try:
                        artifact = digest(log_path)
                    except OSError:
                        artifact = None
                        interrupted = True
                    append(receipt, "observer_terminal", **identity, exit=observer_exit, reaped=True,
                           artifact_sha256=artifact)
            elif observer_attempted:
                append(receipt, "observer_unbound", reconciliation_required=True)
        result = 0 if (not interrupted and not observer_timed_out
                       and launcher_exit == 0 and observer_exit == 0) else 3
        append(receipt, "binder_terminal", exit=result, launcher_exit=launcher_exit,
               observer_exit=observer_exit, observer_timed_out=observer_timed_out)
        return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--plan", type=Path, required=True)
    parser.add_argument("--plan-sha256", required=True)
    parser.add_argument("--invoke", action="store_true")
    parser.add_argument("--ledger", type=Path)
    parser.add_argument("--ledger-sha256")
    parser.add_argument("--grant-commit")
    parser.add_argument("--ack")
    args = parser.parse_args()
    try:
        plan = Plan(read_json(args.plan.absolute(), args.plan_sha256))
        plan.fresh()
        if not args.invoke:
            print('{"state":"dry_observation","launches":0,"writes":0}')
            return 0
        if args.ledger is None:
            raise Refused("immutable ledger bytes required")
        ledger = read_json(args.ledger.absolute(), args.ledger_sha256)
        grant = authorization(ledger, args.grant_commit, args.plan_sha256, args.ack)
        return supervise(plan, grant, args.plan_sha256, args.ledger_sha256)
    except (OSError, Refused, ValueError, TypeError, KeyError, psutil.Error) as exc:
        print(json.dumps(dict(state="refused", reason=str(exc) if isinstance(exc, Refused)
                              else type(exc).__name__)))
        return 3


if __name__ == "__main__":
    raise SystemExit(main())

