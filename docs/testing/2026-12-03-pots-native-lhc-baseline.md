# Pots — Native LHC Execution and Legacy Infrastructure Retirement

## Engineering Record

Date: 2026-12-03
Host: pots
Platform: Z890 / Kubuntu
CPU: Intel Core Ultra 5 245K
Logical CPUs: 14
Physical memory: 30.8 GiB
GPU: AMD Radeon RX 9060 XT
BOINC: 8.2.13
Docker CE: 29.10.1
Docker science wrapper: 22
CVMFS: 2.14.2.0

Status: Production transition completed.
End-to-end scientific validation pending.

## 1. Objective

Reassess the continued necessity of historical LHC@home
Docker compatibility workarounds and custom CPU affinity
management infrastructure.

The original engineering objectives were:

- Maintain correct scientific computation.
- Prevent persistent single-core saturation.
- Distribute computational and thermal load.
- Preserve desktop responsiveness.
- Maintain predictable CPU and memory utilization.
- Avoid unnecessary system privileges.
- Reduce volunteer-side infrastructure complexity.

Current upstream software may have resolved some of the
problems that originally justified custom intervention.

## 2. Initial Problem

LHC@home appeared to be executing normally in BOINC Manager
but was performing negligible scientific computation.

CPU utilization was substantially below the historical
LHC@home workload profile.

The affinity manager reported rotating CPU assignments,
but the actual workload was not generating meaningful
scientific CPU activity.

The affected Theory task was:

    Theory_2922-4800332-1457_1796255395_0

Inspection revealed a Docker container containing only
initialization shell processes and a sleep process.

Reported container CPU utilization was approximately 0%.

Container memory consumption was approximately 3-4 MiB.

## 3. Root Cause Investigation

The original container reported:

    User: 122:127
    Privileged: true
    CapAdd: CAP_SYS_ADMIN
    Effective capabilities: 0

The application initialization log contained repeated
permission errors involving:

- Creation of /scratch.
- Filesystem extraction.
- CVMFS configuration.
- Temporary filesystem mounting.
- File ownership changes.
- Local lighttpd initialization.

Representative errors:

    mkdir: cannot create directory '/scratch':
    Permission denied

    mount: /var/www/lighttpd:
    must be superuser to use mount.

    /etc/cvmfs/default.local: Permission denied

    Local webserver did not start.

    boinc_shutdown called with exit code 206

BOINC additionally reported that the task exited with zero
status without creating the expected finished file.

The failure was traced to an incompatible execution identity
introduced by the historical local Docker wrapper.

## 4. Historical Docker Compatibility Infrastructure

The compatibility wrapper was originally developed in
March 2026 for an earlier BOINC/Docker environment,
primarily involving ATLAS workloads.

The deployed wrapper was located at:

    /usr/bin/docker

The actual Docker executable was located at:

    /usr/bin/docker.real

A dpkg-divert registration protected the wrapper from
Docker package upgrades.

The wrapper intercepted Docker run and create commands,
injecting:

    --privileged --user 122:127

The forced UID/GID was originally intended to address
output file ownership problems.

The current Theory application requires elevated privileges
during container initialization, followed by execution of
scientific workloads under a non-root identity.

The forced UID/GID prevented that initialization sequence
from operating correctly.

The historical wrapper also applied its privilege and user
overrides to unrelated Docker run/create invocations.

This represented an unnecessary system-wide security risk.

The historical ownership correction service,
boinc-chown.service, was no longer installed.

Relevant historical documentation:

    docs/LHC_DOCKER_COMPATIBILITY.md
    docs/LHC_VOLUNTEER_INFRASTRUCTURE_PROPOSAL.md
    docs/TIMELINE.md
    projects/lhc-at-home/notes.md
    scripts/docker_wrapper.sh

Historical documentation is retained as an engineering
record and should not be interpreted as the current
production configuration.

## 5. Production Docker Changes

The LHC project was temporarily suspended and work fetch
was disabled before configuration changes.

The original Docker wrapper, BOINC configuration and
affected task stderr were backed up to:

    /home/pepper/boinc-backups/20261203-111625-docker

The deployed Docker wrapper was replaced with a transparent
passthrough:

    #!/bin/bash
    # Transparent Docker passthrough.
    # Legacy LHC compatibility injections disabled 2026-12-03.
    exec /usr/bin/docker.real "$@"

The historical BOINC configuration directive:

    <docker_container_options>--privileged</docker_container_options>

was removed from the active cc_config.xml.

BOINC successfully reloaded its configuration.

The dpkg-divert registration was retained to facilitate
rollback and avoid unnecessary package-level changes.

Validation results:

PASS: Docker passthrough shell syntax.
PASS: Docker access as interactive user.
PASS: Docker access as boinc user.
PASS: Docker CE CLI package integrity check.
PASS: Existing Docker diversion preserved.
PASS: BOINC configuration reload.
PASS: BOINC client remained operational.
PASS: Docker daemon remained operational.
PASS: Thermal Guardian remained operational.

No Docker daemon or BOINC client restart was required.

## 6. Fresh Theory Container Validation

The original failed Theory task was individually suspended
rather than aborted or deleted.

A fresh downloaded Theory task was allowed to execute:

    Theory_2922-4873070-1457_1796255214_0

The new container reported:

    User: image default
    Privileged: false
    CapAdd: CAP_SYS_ADMIN

The initialization entrypoint executed as UID 0 inside
the container with effective capabilities.

The application subsequently invoked its scientific
workload through runuser using the container's boinc
account.

This restored the initialization sequence expected by
the current application.

The container retained upstream-requested SYS_ADMIN
capability, FUSE device access and shared CVMFS mounting.

Removing blanket privileged execution reduced unnecessary
permissions but does not establish a strong container
security boundary.

## 7. Scientific Initialization Results

PASS: Docker container creation.
PASS: Root initialization.
PASS: Local lighttpd startup.
PASS: CVMFS repository access.
PASS: Scientific job unpacking.
PASS: Rivet version-check progression.
PASS: Scientific software compilation.
PASS: Particle event generation.
PASS: Rivet scientific analysis execution.

The application initially exhibited low CPU utilization
while retrieving scientific software dependencies through
CVMFS.

The process tree subsequently advanced through:

    runRivet.sh
    make
    g++
    cc1plus

The application then entered scientific execution with:

    rivetvm.exe
    agile-runmc

Observed accumulated CPU times:

    Process         11:23:28    11:23:39
    rivetvm.exe     21 sec      25 sec
    agile-runmc     45 sec      52 sec

Combined CPU time increased by approximately 11 seconds
over an 11-second observation interval.

Container CPU utilization reached 118% in one sample,
using Linux multicore CPU accounting.

Container memory consumption reached approximately 170 MiB.

These observations establish genuine computational activity
rather than an idle initialization wrapper.

Successful work-unit completion, result upload and
server-side scientific validation remain unverified.

## 8. CVMFS Findings

CVMFS version:

    2.14.2.0

All four required repositories were mounted and online:

    cvmfs-config.cern.ch
    grid.cern.ch
    sft.cern.ch
    alice.cern.ch

Reported I/O errors: zero.

The SFT repository had received approximately 264 MiB
during the observed initialization period.

Reported SFT cache hit rate: approximately 50.1%.

The shared CVMFS cache was approximately 94.8% utilized.

No cache clearing, cache resizing or CVMFS service restart
was performed.

The observed initialization delay was consistent with
on-demand scientific software retrieval and compilation.

A local HTTP proxy was not configured.

The application continued using direct connections.

Proxy configuration remains a possible future efficiency
improvement, not a prerequisite demonstrated by this test.

## 9. Remaining Docker Mount Warning

The fresh container continued to report:

    mount: /var/www/lighttpd:
    cannot mount tmpfs read-only.

Despite this warning:

- The local webserver started.
- CVMFS repository access succeeded.
- Job unpacking succeeded.
- Scientific software compilation proceeded.
- Particle event generation and analysis began.

The warning was therefore nonfatal during initialization
and initial scientific execution.

Its effect on final output packaging and result upload
remains unverified.

The historical explanation attributing the mount problem
solely to an absent SYS_ADMIN capability is insufficient,
because the current container possesses that capability
while still reporting the warning.

No additional privilege escalation was introduced.

## 10. Custom Affinity Manager Investigation

The existing affinity infrastructure consists of:

    /usr/local/bin/boinc_affinity.sh
    /usr/local/libexec/boinc/lhc_affinity.py
    /usr/local/bin/lhc_affinity_watch.sh

Associated systemd units:

    boinc-affinity.service
    lhc-affinity-watch.service
    lhc-affinity-watch.timer

The established configuration assigned four logical CPUs
at a time, rotating through all fourteen logical CPUs at
approximately ten-second intervals.

The rotation algorithm successfully demonstrated valid
CPU assignments and wraparound.

Docker descendant detection was also demonstrated.

During one inspection, all twelve container processes
shared the expected four-CPU affinity mask:

    Cpus_allowed_list: 0-1,12-13

However, subsequent inspections demonstrated intermittent
loss of Docker process coverage.

The deployed docker_roots() implementation explicitly
excluded paused containers:

    and not state.get('Paused')

The affinity restoration logic restored original CPU masks
when previously managed processes were no longer retained.

Consequently, temporary Docker pauses could cause the
manager to release container CPU restrictions even though
the associated BOINC workload had not permanently ended.

Runtime logs showed repeated fluctuations between:

    processes=1 threads=2

and substantially larger detected process trees.

An unrestricted container affinity mask was also observed:

    Cpus_allowed_list: 0-13

The observed behavior is consistent with the identified
paused-container detection defect.

A synchronized pause/resume regression test was not
performed.

A correction was proposed but not deployed, because the
continued necessity of custom affinity management itself
was subsequently brought into question.

## 11. Native Execution Experiment

The custom affinity manager was stopped to evaluate
current upstream BOINC and Linux scheduling behavior
without custom CPU rotation.

The existing Theory workload continued executing.

Einstein@home and MilkyWay@home remained suspended,
providing an isolated LHC execution environment.

Initial visual observations:

- CPU activity distributed across multiple logical CPUs.
- No persistent single-core saturation apparent.
- Physical memory approximately 9.2 GiB.
- Swap approximately 148 KiB.
- GPU utilization approximately 1%.
- No immediate resource-management anomaly apparent.

The observed CPU distribution differed favorably from the
historical behavior that motivated custom affinity rotation.

These observations suggest that native scheduling may now
be adequate for the current Theory workload.

The specific cause of the improved behavior has not been
attributed to a particular BOINC, Linux, Docker or CERN
software change.

No claim is made that upstream developers implemented a
particular correction in response to earlier reports.

The native execution experiment retains existing BOINC
preferences, Thermal Guardian and single-task LHC
concurrency.

It is not a completely unrestricted execution test.

Results from Theory should not automatically be generalized
to ATLAS, CMS or other LHC application types.

## 12. Retirement of Automatic Affinity Activation

The following production commands were executed:

    sudo systemctl disable --now lhc-affinity-watch.timer

    sudo systemctl stop lhc-affinity-watch.service \
        boinc-affinity.service

Final enablement verification:

    lhc-affinity-watch.timer     disabled
    lhc-affinity-watch.service   static
    boinc-affinity.service       static
    thermal-guardian.service     enabled

Final runtime verification:

    lhc-affinity-watch.timer     inactive
    lhc-affinity-watch.service   inactive
    boinc-affinity.service       inactive
    boinc-client.service         active
    thermal-guardian.service     active

PASS: Affinity timer disabled.
PASS: Affinity timer inactive.
PASS: Affinity watcher inactive.
PASS: Affinity manager inactive.
PASS: BOINC client remains active.
PASS: Thermal Guardian remains enabled and active.

The custom affinity infrastructure remains installed
but is no longer automatically activated through its
previous timer enablement.

No service files or development source files were deleted.

## 13. Systemd Dependency Verification

The loaded BOINC client dependencies were inspected.

Effective dependencies:

    Requires=sysinit.target docker.service system.slice -.mount
    Wants=vboxdrv.service
    BindsTo=
    Upholds=

The affinity timer and services were absent from BOINC's
effective activation dependencies.

The affinity units retain:

    After=boinc-client.service
    Requisite=boinc-client.service
    PartOf=boinc-client.service

The timer also retains its installation directive:

    WantedBy=boinc-client.service

Disabling the timer removed its automatic installation
relationship from BOINC's effective Wants dependencies.

The remaining PartOf and Requisite relationships do not
independently activate inactive affinity services during
normal BOINC startup.

PASS: No automatic affinity activation path identified
through the inspected BOINC unit dependencies.

No BOINC restart or workstation reboot was performed,
in order to preserve the executing scientific workload.

Post-reboot behavior is therefore supported by configuration
inspection but not independently runtime-tested.

## 14. Final Production Configuration

Component                     Status

BOINC client                  Active
Docker daemon                 Active
Thermal Guardian              Enabled and active
Native Linux scheduling       Active
Native BOINC scheduling       Active
LHC affinity timer            Disabled and inactive
LHC affinity watcher          Static and inactive
LHC affinity manager          Static and inactive
Docker privilege injection    Removed
Docker UID/GID injection      Removed
Docker executable diversion   Retained
Failed original Theory task   Suspended and preserved
Fresh Theory task             Scientific execution observed
LHC concurrency               One task
LHC new work fetch             Disabled
Einstein@home                 Suspended during test
MilkyWay@home                 Suspended during test

The existing affinity source code, systemd units,
regression tests and historical documentation are retained
for possible future use.

## 15. Resource Policy

Native BOINC and Linux scheduling are now the preferred
experimental execution baseline.

Existing BOINC CPU preferences remain unchanged.

The previously proposed resource targets were:

    Interactive CPU-time allowance: 80%
    Idle CPU-time allowance:        95%
    Custom rotating CPU window:     4 CPUs

Strict individual-core enforcement of these percentages
was neither implemented nor verified.

The custom four-CPU rotation policy is no longer active.

The 95% idle CPU-time allowance was not configured during
this session.

Further resource-management development is deferred until
native execution demonstrates a reproducible need for it.

Thermal Guardian remains an independent safety mechanism
and is not included in the affinity infrastructure
retirement.

## 16. Acceptance Criteria

The native execution baseline should demonstrate:

- Successful scientific task completion.
- Successful result upload.
- Successful server-side validation.
- Acceptable sustained CPU temperatures.
- Normal desktop responsiveness.
- Stable memory utilization.
- Negligible swap pressure.
- No persistent single-core saturation.
- No requirement for blanket privileged Docker execution.

Initial scientific execution has passed.

Long-duration acceptance remains pending.

## 17. Outstanding Issues

WARN: Temporary filesystem mount warning remains.

WARN: No local HTTP proxy configured.

PENDING: Successful Theory task completion.

PENDING: Successful result packaging and upload.

PENDING: Server-side scientific validation.

PENDING: Sustained native scheduling validation.

PENDING: Independent ATLAS and CMS validation.

PENDING: Runtime verification after a BOINC restart
or workstation reboot.

DEFERRED: Paused-container affinity detection correction.

DEFERRED: Custom affinity regression testing.

DEFERRED: LHC concurrency expansion.

DEFERRED: Revised CPU-time allowance policy.

DEFERRED: Permanent removal of the Docker executable
diversion.

DEFERRED: Canonical repository reconciliation with the
current deployed Docker passthrough and BOINC configuration.

The historical repository wrapper still contains privilege
and UID/GID injections. It must not be redeployed without
review.

## 18. Recovery Procedures

### Reactivate custom affinity management

Only if native scheduling exhibits a reproducible resource
distribution problem:

    sudo systemctl enable --now lhc-affinity-watch.timer

Verify:

    systemctl is-active lhc-affinity-watch.timer
    systemctl status boinc-affinity.service --no-pager
    journalctl -u boinc-affinity.service -n 30 --no-pager

The known paused-container detection defect should be
addressed before relying on this infrastructure for strict
continuous CPU confinement.

### Restore historical Docker configuration

Emergency rollback files are retained at:

    /home/pepper/boinc-backups/20261203-111625-docker

The historical configuration can be restored if explicitly
required for controlled investigation.

However, restoring the old wrapper would reintroduce
blanket privileged execution and the forced UID/GID
responsible for the observed Theory initialization failure.

It is not recommended as a normal recovery procedure.

## 19. Repository and Change-Control Policy

The canonical development repository remains:

    ~/boinc-devel

Historical engineering records and implementations are
preserved.

Today's report constitutes an independent documentation
change.

Unrelated staged, unstaged and untracked Thermal Guardian
development must not be included in this commit.

No unvalidated affinity correction is being committed or
deployed as part of this engineering record.

Future repository reconciliation should distinguish
historical compatibility infrastructure from approved
current production configuration.

## 20. Conclusion

Today's investigation restored useful LHC@home Theory
scientific computation while reducing unnecessary Docker
privileges and eliminating an incompatible forced
container execution identity.

The investigation also identified a defect in the custom
affinity manager involving temporary Docker pauses.

Rather than immediately introducing additional custom
software, native Linux and BOINC scheduling were evaluated.

Initial observations suggest that the historical persistent
single-core saturation problem may no longer affect the
current Theory workload.

Automatic activation of the custom affinity infrastructure
has therefore been retired for the native execution trial.

Thermal Guardian remains operational.

The original engineering work is preserved for possible
future use, but custom intervention should only be
reintroduced when supported by reproducible evidence.

The preferred engineering direction is now:

    Simplification through demonstrated upstream reliability.

Production transition: PASS.
Initial scientific execution: PASS.
Automatic affinity retirement: PASS.
Sustained scientific execution: PENDING.
End-to-end scientific validation: PENDING.

End of engineering record.
