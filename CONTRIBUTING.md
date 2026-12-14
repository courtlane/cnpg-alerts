# Contributing

## Tools

- `make`
- `jsonnet`, `jsonnetfmt` and `jsonnet-lint` from [go-jsonnet](https://github.com/google/go-jsonnet) v0.22.0:

  ```sh
  go install github.com/google/go-jsonnet/cmd/jsonnet@v0.22.0
  go install github.com/google/go-jsonnet/cmd/jsonnetfmt@v0.22.0
  go install github.com/google/go-jsonnet/cmd/jsonnet-lint@v0.22.0
  ```

- Docker. `make test` runs `promtool` from the Docker image pinned in the `Makefile`. To use a local binary instead, run
  `make test PROMTOOL=promtool`.

## Changing a rule

1. Edit the jsonnet in `alerts/`. Do not edit anything in `build/` by hand, it is rendered from the jsonnet.
2. Run `make fmt` to format the jsonnet.
3. Run `make test`. It checks the formatting, lints, renders the rule files into `build/` and runs
   `promtool check rules`.
4. Run `make build` and commit the changes in `build/` together with the jsonnet. Render with go-jsonnet v0.22.0,
   other versions can format the YAML differently.

The rendered files in `build/` are committed, so the pull request shows the resulting rules. CI runs
`make check-build`, which renders the rules again and fails if `build/` differs from the commit: changed, deleted or
new uncommitted files. You can run it locally after committing.

Rules must be valid PromQL and must not contain a namespace, pod name or cluster name.

## Commit messages

Commits follow [Conventional Commits](https://www.conventionalcommits.org). The type decides the next version:

| Type | Use for | Release |
| --- | --- | --- |
| `fix:` | corrected expression, description or label | patch |
| `feat:` | new alert or configuration field | minor |
| `feat!:`, `fix!:` | removed or renamed alert, changed default | minor before 1.0.0, major afterwards |
| `docs:`, `test:`, `ci:`, `chore:` | everything else | none |

## Releases

Changes reach `main` only through pull requests. Every merge runs the tests first. release-please starts only after they
pass and keeps a release pull request open. Merging it updates `CHANGELOG.md`, creates the tag and the GitHub Release,
and attaches the rendered rules.

The release pull request is opened only after a `feat:` or `fix:` commit lands on `main`; with squash or merge commits
it is the title of that commit that counts.

Repository setting required once: **Settings → Actions → General → Workflow permissions → Allow GitHub Actions to
create and approve pull requests**.

The test workflow does not start on the release pull request, because GitHub does not start workflows for pull requests
opened with the default `GITHUB_TOKEN`. After the merge the tests run before the tag and the release are created. If
they fail, nothing is released: merge a pull request with the fix and the release follows once the tests pass.

### A release without files

The GitHub Release exists for a few seconds before the `upload-rules` job attaches the files. If that job fails, the
release has no files and the `releases/latest/download/...` link from the README returns 404. To fix it, open the failed
run of the `release` workflow and choose **Re-run failed jobs**. Do not choose **Re-run all jobs**: release-please would
find nothing to release and the upload would be skipped.
