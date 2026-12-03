# Worker reports

Create unique reports from the role templates. Never fabricate an observation or overwrite an earlier result.

| Role | Path on its own branch | Format |
| --- | --- | --- |
| 01 runtime | `runtime/<run-id>/report.json` | runtime-report.schema.json |
| 02 adapter | `adapter/<run-id>/report.md` | templates/adapter-report.md |
| 03 image | `image/<run-id>/report.md` | templates/image-report.md |
| 04 audit | `audit/<run-id>/report.md` | templates/audit-report.md |

These paths are beneath `coordination/rtx-laptop/reports/`. Read the authoritative rtx-laptop-coordination-20261203 branch for current status/ledger, not this branch's initial copies. Send report PRs to that coordination branch. Issue #3 is the append-only fallback.
