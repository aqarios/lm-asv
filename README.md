# lm-asv

**Benchmark results: [aqarios.github.io/lm-asv](https://aqarios.github.io/lm-asv/)**

Benchmark results of [luna-model](https://github.com/aqarios/luna-model), measured with
[airspeed velocity](https://asv.readthedocs.io) (asv) on a dedicated benchmark machine and
published as a GitHub Pages site.

The benchmarks live in luna-model under `py-lunamodel/benchmarks/`. This repository keeps the
results, the asv configuration that measures only releases, the nightly script `run.sh`, and the
workflow that publishes the site.

## How it works

1. Every night, `run.sh` updates a clone of luna-model and gives asv the release tags that are on
   PyPI, one at a time and newest first. `install-release.sh` installs the released wheel from
   PyPI, so nothing is built. It refuses commits without a release tag. Furthermore, asv runs only
   the benchmarks that have no result for a release yet. Consequently, a run measures new releases
   and new or changed benchmarks, and skips everything else.
2. After each release with new results, `run.sh` commits them and pushes them to `main`.
3. The push starts `.github/workflows/pages.yml`, which runs `asv publish` and deploys the
   [site](https://aqarios.github.io/lm-asv/).

A benchmark shows "n/a" for releases that do not have the API it uses. Its graph starts at the
first release that has the API.

## View the results locally

In this repository:

```sh
git clone https://github.com/aqarios/luna-model.git luna-model
uvx asv@0.6.6 publish
uvx asv@0.6.6 preview
```

## Add a benchmark

Add it in luna-model under `py-lunamodel/benchmarks/`. Test it against your working tree, in
`py-lunamodel/`:

```sh
uv run --with asv --with memray asv run --python=same --quick
```

The next nightly run after the merge into luna-model `main` measures it for all releases.
