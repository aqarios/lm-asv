#!/usr/bin/env bash
# Benchmark new luna-model releases on this machine and push the results to main.
#
# The script keeps a clone of aqarios/luna-model in luna-model/ (ignored by git). The clone has the
# benchmarks and the tags. asv.conf.json points asv at the clone and at results/.
#
# Set ASV_CPU_AFFINITY (e.g., 32-47) to run the benchmarks on fixed cores.
set -euo pipefail
cd "$(dirname "$0")"
asv=(uvx asv@0.6.6)

[ -d luna-model ] || git clone -q https://github.com/aqarios/luna-model.git luna-model
git -C luna-model fetch -q --tags --force origin
git -C luna-model reset -q --hard origin/main

[ -f ~/.asv-machine.json ] || "${asv[@]}" machine --yes
# Only releases that are on PyPI: asv keeps a failed install as a result and does not try it again.
# --skip-existing runs only benchmarks without a result, i.e., new releases and new or changed benchmarks.
# Exit code 2 means that some benchmarks failed; asv saved the results of the others.
for tag in $(git -C luna-model tag -l 'v*' | grep -v -e -); do
    curl -sfo /dev/null "https://pypi.org/pypi/luna_model/${tag#v}/json" && echo "$tag"
done | "${asv[@]}" run HASHFILE:- --skip-existing ${ASV_CPU_AFFINITY:+--cpu-affinity "$ASV_CPU_AFFINITY"} ||
    [ $? -eq 2 ]

git add results
git diff --cached --quiet && exit 0
hashes=$(git diff --cached --name-only --diff-filter=A -- results | sed -n 's|.*/\([0-9a-f]\{8\}\)-[^/]*\.json$|\1|p')
releases=$(for h in $hashes; do git -C luna-model describe --tags --exact-match "$h"; done | sort -uV | xargs)
git commit -qm "bench: asv results${releases:+ for $releases}"
git pull -q --rebase origin main
git push -q origin HEAD:main
