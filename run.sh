#!/usr/bin/env bash
# Benchmark the luna-model releases on this machine, and push the results of each release to main.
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
# Newest release first. Only releases that are on PyPI: asv keeps a failed install as a result and
# does not try it again. --skip-existing runs only benchmarks without a result, i.e., a new release
# and new or changed benchmarks. Exit code 2 means that some benchmarks failed; asv saved the others.
for tag in $(git -C luna-model tag -l 'v*' | grep -v -e - | sort -rV); do
    curl -sfo /dev/null "https://pypi.org/pypi/luna_model/${tag#v}/json" || continue
    "${asv[@]}" run "$tag^!" --skip-existing ${ASV_CPU_AFFINITY:+--cpu-affinity "$ASV_CPU_AFFINITY"} ||
        [ $? -eq 2 ] || echo "asv failed for $tag" >&2
    git add results
    git diff --cached --quiet && continue
    git commit -qm "bench: asv results for $tag"
    git pull -q --rebase origin main
    git push -q origin HEAD:main
done
