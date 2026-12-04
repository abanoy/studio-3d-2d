"""CPU-only binder and frozen-observer tests. No renderer or DLL is started."""
import importlib.util
import json
from pathlib import Path
import tempfile
import time
import unittest
from unittest.mock import Mock, patch

import binder as b

PLAN = "a"*64
LEDGER = "b"*64
COMMIT = "c"*40
RUN = "20261204T012345Z-runtime-fixture"
ACK = f"{COMMIT}/3/{RUN}"
GRANT = dict(grant_commit=COMMIT, epoch=3, run_id=RUN, worker_id="01-runtime", authorization=b.AUTH)


class BinderTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.plan = Mock()
        self.plan.state = self.root
        self.plan.results = self.root/"results"
        self.plan.results.mkdir()
        self.plan.portable = self.root/"portable"
        self.plan.runtime = self.root/"runtime"
        self.plan.environment = {}
        self.plan.data = dict(launcher_sha256=PLAN, observer_sha256=LEDGER, binder_sha256=PLAN)
        self.plan.launcher_python = self.root/"fake-launcher.exe"
        self.plan.observer_python = self.root/"fake-observer.exe"
        self.plan.sidecar = self.root/"fake-observer.py"
        self.plan.launcher.return_value = [self.plan.launcher_python]
        self.job = self.plan.results/("job-"+"a"*32)
        self.job.mkdir()
        (self.job/"profile").mkdir()

    def phases(self):
        path, = self.root.glob("*.claim.jsonl")
        return [json.loads(line) for line in path.read_bytes().splitlines()]

    def test_grant_exact_plan_and_ack(self):
        lock = dict(format="has_rtx_gpu_lock_1", state="held", worker_id="01-runtime",
                    epoch=3, stop_confirmed=False, run_id=RUN,
                    note=f"{b.AUTH} plan-sha256={PLAN}")
        self.assertEqual(b.authorization(lock, COMMIT, PLAN, ACK), GRANT)
        for bad in (dict(lock, state="free"), dict(lock, epoch=2), dict(lock, note="other")):
            with self.assertRaises(b.Refused):
                b.authorization(bad, COMMIT, PLAN, ACK)
        with self.assertRaises(b.Refused):
            b.authorization(lock, COMMIT, PLAN, "")

    def test_ambiguous_spawn_retains_claim_and_no_retry(self):
        def uncertain(*args, **kwargs):
            self.assertEqual([r["phase"] for r in self.phases()], ["claimed","launcher_spawn_intent"])
            raise OSError("synthetic ambiguous spawn")

        launch = Mock(side_effect=uncertain)
        self.assertEqual(b.supervise(self.plan, GRANT, PLAN, LEDGER, launch), 3)
        self.assertTrue(self.phases()[-1]["reconciliation_required"])
        with self.assertRaises(FileExistsError):
            b.supervise(self.plan, GRANT, PLAN, LEDGER, launch)
        launch.assert_called_once()

    def test_missing_multiple_or_replaced_child(self):
        parent, child, replaced, handle = Mock(), Mock(), Mock(), Mock()
        child.pid = replaced.pid = 12
        child.create_time.return_value = 100
        replaced.create_time.return_value = 101
        for process in (child, replaced):
            process.cmdline.return_value = ["fake","--render"]
            process.cwd.return_value = str(self.job)
        (self.job/"helper.log").write_bytes(b"synthetic\n")
        handle.poll.return_value = None
        for case, children, expected in (
            ("missing", [[]], "no unique"),
            ("multiple", [[child,replaced]], "multiple"),
            ("replaced", [[child],[replaced]], "changed"),
        ):
            ticks = [0, 1, 26] if case == "missing" else [0, 1]
            with self.subTest(case=case), patch.object(b.psutil,"Process",return_value=parent), \
                    patch.object(b.time,"monotonic",side_effect=ticks), patch.object(b.time,"sleep"), \
                    patch.object(b,"observe"), self.assertRaisesRegex(b.Refused, expected):
                parent.children.side_effect = children
                b.bind_child(self.plan, GRANT, handle)

    def test_pid_start_command_and_profile_mismatch(self):
        parent, child = Mock(), Mock()
        parent.pid, child.pid = 10, 12
        parent.create_time.return_value, child.create_time.return_value = 90, 100
        parent.exe.return_value = str(self.plan.launcher_python)
        parent.cmdline.return_value = [str(self.plan.launcher_python)]
        child.exe.return_value = str(self.plan.portable/"has-openremix.exe")
        child.cwd.return_value = str(self.job)
        child.cmdline.return_value = list(map(str, [self.plan.portable/"has-openremix.exe", "--render",
            self.plan.portable/"fixtures/neutral-room.hasrtx", self.plan.runtime/"remix.dll",
            self.job/"image.bmp", "64", self.job/"cancel", b.OPT_IN]))
        for ppid, started, profile, valid in (
            (10,100,self.job/"profile",True), (11,100,self.job/"profile",False),
            (10,101,self.job/"profile",False), (10,100,self.root,False),
        ):
            child.ppid.return_value = ppid
            child.environ.return_value = {"REMIX_CONFIG_DIR": str(profile)}
            args = (self.plan,GRANT,parent,90,child,started,self.job)
            if valid:
                self.assertEqual(b.observe(*args)["child_pid"], 12)
            else:
                with self.assertRaises(b.Refused):
                    b.observe(*args)
        child.environ.return_value = {"REMIX_CONFIG_DIR": str(self.job/"profile")}
        child.exe.return_value = str(self.root/"other.exe")
        with self.assertRaises(b.Refused):
            b.observe(self.plan,GRANT,parent,90,child,100,self.job)

    def simulate(self, age, observer_exit, replacement=False):
        handle, observer = Mock(), Mock()
        handle.pid, observer.pid = 10, 11
        handle.poll.return_value = None
        handle.wait.return_value = 3
        observer.wait.return_value = observer_exit
        launch = Mock(side_effect=[handle, observer])
        started = time.time()-age
        ids = (b.stamp(self.job), b.stamp(self.job/"profile"))
        if replacement:
            prior = self.job/"different-profile"
            prior.mkdir()
            ids = (ids[0], b.stamp(prior))
        returned = (dict(parent_started=started, child_pid=12, job=str(self.job)), started, ids)
        result = b.supervise(self.plan, GRANT, PLAN, LEDGER, launch, Mock(return_value=returned))
        return result, launch

    def test_slot_30_already_missed(self):
        result, launch = self.simulate(30, 0)
        self.assertEqual(result, 3)
        launch.assert_called_once()
        self.assertIn("first slot missed", self.phases()[-2]["reason"])

    def test_profile_replacement_before_observer(self):
        result, launch = self.simulate(5, 0, replacement=True)
        self.assertEqual(result, 3)
        launch.assert_called_once()
        self.assertIn("profile replaced", self.phases()[-2]["reason"])

    def test_observer_failure_retains_binding_receipt_and_digest(self):
        result, launch = self.simulate(5, 3)
        self.assertEqual(result, 3)
        self.assertEqual(launch.call_count, 2)
        argv = launch.call_args.args[0]
        binding, = self.root.glob("*.binding.json")
        self.assertEqual(argv[-1], b.digest(binding))
        phases = self.phases()
        self.assertEqual(phases[-2]["exit"], 3)
        self.assertTrue(phases[-1]["cleanup_confirmation_required"])


class FrozenObserverTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = Path(__file__).resolve().parent.parent/"worker03-pipeline-sidecar"/"sidecar.py"
        b.pinned(path, b.SIDECAR)
        spec = importlib.util.spec_from_file_location("pinned_observer_cpu_fixture", path)
        cls.sidecar = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(cls.sidecar)

    def trial(self, age, delay):
        with tempfile.TemporaryDirectory() as folder:
            profile = Path(folder)
            observer = self.sidecar
            clock = [age]
            binding = Mock()
            binding.job = binding.profile = profile
            binding.grant = GRANT
            binding.elapsed.side_effect = lambda: clock[0]
            # Initial run check is immediate. The final check inside issue()
            # crosses the slot boundary in the delayed case.
            def fake_check():
                if fake_check.called:
                    clock[0] += delay
                fake_check.called = True
            fake_check.called = False
            binding.check.side_effect = fake_check
            with patch.object(observer, "collect", side_effect=observer.Refused("synthetic unresolved")) as collect:
                result = observer.run(binding, True)
            return clock[0], result, (profile/"pipelines.request").exists(), collect.call_count

    def test_unresolved_first_suppresses_second(self):
        for age, state, writes in ((32, "unconfirmed", True), (32.001, "missed", False)):
            with self.subTest(age=age):
                _, result, marker, attempts = self.trial(age, 0)
                self.assertEqual([r["state"] for r in result], [state])
                self.assertEqual(marker, writes)
                self.assertEqual(attempts, int(writes))

    def test_known_gap_delayed_last_validation_crosses_slot_before_marker(self):
        elapsed, result, marker, attempts = self.trial(31.9, .2)
        self.assertGreater(elapsed, 32)
        self.assertEqual([r["state"] for r in result], ["unconfirmed"])
        self.assertTrue(marker, "known frozen-observer timing gap")
        self.assertEqual(attempts, 1)


if __name__ == "__main__":
    unittest.main()

