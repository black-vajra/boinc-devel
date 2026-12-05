# Pots BOINC Engineering Journal

Date: 2026-12-05
Host: pots
Platform: Z890 / Intel Core Ultra 5 245K
OS: Kubuntu 24.04.5 LTS
Kernel: 6.17.0-40-generic
BOINC: 8.2.13
Docker: 29.10.1

## 1. Objectives

- Evaluate recent BOINC scientific throughput.
- Separate anomalous execution periods from historical
  productive baselines.
- Investigate the remaining Theory Docker output failure.
- Preserve native BOINC resource management.
- Avoid introducing persistent local compatibility overrides.
- Prepare a seven-day comparative observation period.

## 2. Performance investigation

Reviewed project credit graphs, local job completion logs,
BOINC journal entries, current task state, application
configuration and system resource utilization.

Active projects:

- Einstein@home
- LHC@home
- MilkyWay@home

Historical cumulative failure rates are not considered
representative of current repaired conditions.

The recent LHC anomaly must be characterized separately
from previously productive execution periods.

Historical records will be retained in their entirety.
Exclusion of anomalous intervals applies to comparative
analysis, not deletion of source data.

The exact anomaly boundaries remain to be established.

## 3. CMS execution

PASS: A long-duration CMS task completed locally on
2026-12-05 at approximately 06:26 EST.

Task:
CMS_34953_1796253508.400597_0

Recorded CPU time:
121585.4 seconds (33.77 CPU hours)

Recorded elapsed time:
45232.28 seconds (12.56 hours)

Approximate average CPU utilization:
2.69 logical CPU equivalents.

Local exit status: 0.

The result is encouraging evidence of sustained CMS
execution under native BOINC management.

Independent task-level server validation remains pending.

## 4. Theory Docker investigation

Failed task:
Theory_2922-4873070-1457_1796255214_0

Failure date:
2026-12-03

Production application components:

- Dockerfile_2025_07_03
- entrypoint_2025_08_06.sh
- job_2025_04_15.toml
- docker_wrapper_2026_10_13_x86_64-pc-linux-gnu

The previous removal of legacy local Docker overrides
restored successful container initialization and
scientific application execution.

Recovered application log:

    job: unpack exitcode=0
    job: run exitcode=0
    job: cpuusage=1123

Approximately 18 minutes and 43 seconds of application
CPU usage were recorded.

A 73898-byte output.tgz archive was produced.

PASS: Archive readable by host BOINC account.
PASS: Archive compression integrity.
PASS: Destination project directory writable.
FAIL: Shared source directory writable.

BOINC reported:

    mv: cannot move 'slots/5/shared/output.tgz'
    to the project result file: Permission denied

The observed failure occurred during output handoff,
after successful local application execution.

Scientific validation by CERN was not established.

## 5. Confirmed filesystem defect

Host BOINC identity:

    UID=122
    GID=127

BOINC identity observed in a cached Theory image:

    UID=1000
    GID=1000

Container default execution identity:

    UID=0
    GID=0

Original filesystem permissions:

    slots/5/             boinc:boinc 771
    slots/5/shared/      root:root   755
    shared/output.tgz    root:root   644

The host BOINC account could read the output archive
but lacked permission to modify entries in the shared
source directory.

No relevant AppArmor denial was identified in the
supplied diagnostic output.

## 6. Source-level investigation

The production Theory entrypoint contains:

    if [[ -d "/boinc_slot_dir" ]]; then
        in_container=1
        SLOT_DIR="/boinc_slot_dir"
        OUT_DIR="${SLOT_DIR}/shared"
        mkdir -p "${OUT_DIR}"

The container initializes as root.

Scientific execution subsequently takes place through
runuser under the container's internal boinc account.

Output packaging and shutdown handling execute under
the root initialization context.

The shared-directory initialization does not explicitly
ensure host-side BOINC write access.

This is consistent with the observed root-owned shared
directory and failed result handoff.

The appropriate upstream responsibility may reside in
the Theory entrypoint, Docker wrapper, or their interface.

## 7. Forensic preservation

Backup location:

    ~/boinc-backups/theory-permissions-20261205-084308

Preserved files:

- output.tgz
- runRivet.log
- runuser.log
- shutdown
- Dockerfile_2025_07_03
- job_2025_04_15.toml
- entrypoint_2025_08_06.sh
- original-permissions.txt

PASS: All eight files verified against SHA-256 checksums.

Raw scientific output and downloaded application files
remain outside the Git repository.

## 8. Controlled local correction

Confirmed that slot 5 was unassigned before modification.

Applied:

    sudo chown boinc:boinc \
        /var/lib/boinc-client/slots/5/shared

    sudo chmod 771 \
        /var/lib/boinc-client/slots/5/shared

Result:

    drwxrwx--x 771 boinc:boinc

Verified as host BOINC user:

- Directory write access.
- Temporary file creation.
- File rename.
- File removal.

PASS: BOINC can create, rename and remove directory entries.

No recursive ownership changes were applied.

No distributed CERN application files were modified.

No BOINC restart was required.

This was a one-time local workaround and experimental
verification of the underlying permissions defect.

It is not a permanent lifecycle correction.

A newly initialized Theory task may reproduce the defect.

## 9. Upstream collaboration

Prepared a detailed follow-up for:

https://github.com/BOINC/boinc/discussions/6958

Proposal: Zero-Config Volunteer Computing for LHC@home

Relevant maintainers:

- @lfield
- @davidpanderson
- @AenBleidd

The report describes:

- Successful local scientific execution.
- Failed output handoff.
- Confirmed directory ownership defect.
- Relevant production entrypoint code.
- Forensic evidence preservation.
- Controlled local corrective action.
- Successful filesystem verification.
- Limitations of the local workaround.
- Request for an upstream lifecycle correction.

Publication and upstream response are not independently
verified in this journal.

## 10. Engineering decisions

Retain native BOINC resource management.

Do not reinstate:

- Legacy Docker privilege overrides.
- Forced container UID/GID overrides.
- Persistent ownership correction services.
- Custom LHC CPU affinity management.

Prefer a permanent upstream correction over another
persistent local compatibility layer.

No additional production modifications are planned
for this investigation without new evidence.

## 11. Seven-day observation plan

Provisional observation window:

    2026-12-05 through 2026-12-12

Objective:

Evaluate the three projects under normal BOINC scheduling
without unnecessary manual workload switching.

Parallel participation does not require simultaneous
execution of every application.

Record:

- Local task completions.
- Server-validated results.
- Application-specific failure rates.
- CPU hours and elapsed time.
- Scientific workload characteristics.
- CPU temperatures and throttling.
- RAM and swap utilization.
- Desktop responsiveness.
- Work availability and scheduling interruptions.
- Any additional configuration changes.

Compare with previously productive historical intervals.

Exclude confirmed anomalous intervals from normal
performance comparisons while retaining raw records.

Credit remains a secondary diagnostic metric.

Einstein work-fetch eligibility must be verified before
declaring the three-project observation fully operational.

Theory remains a separately tracked unresolved workload
until successful output delivery and validation occur.

## 12. Outstanding objectives

PENDING: Determine exact historical anomaly boundaries.

PENDING: Confirm Einstein work-fetch eligibility.

PENDING: Obtain a fresh Theory task.

PENDING: Verify recurring shared-directory behavior.

PENDING: Obtain upstream guidance or correction.

PENDING: Verify successful Theory result delivery.

PENDING: Verify CERN scientific validation.

PENDING: Complete seven-day comparative observation.

## 13. Overall assessment

PASS: Native CMS sustained execution demonstrated locally.

PASS: Theory scientific application execution demonstrated.

PASS: Theory output archive generated.

PASS: Filesystem failure isolated and reproduced.

PASS: Forensic evidence preserved and verified.

PASS: Targeted directory correction verified.

WARN: Permanent Theory permissions correction unresolved.

WARN: Fresh Theory end-to-end validation outstanding.

The system remains suitable for continued observation
under native BOINC resource management, subject to the
unresolved Theory output-handoff defect.
