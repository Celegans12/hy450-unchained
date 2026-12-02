#!/bin/bash
# Initial commit of the public repo (generic author identity, no personal email).
cd <project>/hy450-open || exit 1
git add -A
git -c user.name="hy450 builder" -c user.email="builder@localhost" commit -q -F - <<'EOF'
Initial public release of the HY450 research notebook

Findings, scripts, patches and builds for the Magcubic HY450 projector
(Allwinner H713): stock firmware audit, malware/backdoor mitigations,
kernel modules, Mali GPU driver ports, mainline Linux 6.18 board profile
and the Android 17 plan.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -1
git show --stat --format='%an <%ae>' HEAD | head -3
echo "files in commit: $(git ls-tree -r HEAD --name-only | wc -l)"
