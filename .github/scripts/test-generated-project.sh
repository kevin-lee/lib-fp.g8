#!/usr/bin/env bash
# Generates a project from this template with the giter8 CLI and builds it.
# Usage: .github/scripts/test-generated-project.sh [work-dir]
# Needs `cs` (coursier) and `sbt` on the PATH, and JDK 17 or later.

set -euo pipefail

giter8_version="0.18.0"
expected_sbt_major="2"

template_dir="$(cd "$(dirname "$0")/../.." && pwd)"
work_dir="${1:-$(mktemp -d)}"
mkdir -p "$work_dir"

echo "Template: $template_dir"
echo "Work dir: $work_dir"

cd "$work_dir"
cs launch "org.foundweekends.giter8:giter8_2.13:${giter8_version}" -- \
  "file://${template_dir}" \
  --github_username=test-user </dev/null

cd repo-name

if ! grep -Eq "^sbt\.version=${expected_sbt_major}\." project/build.properties; then
  echo "ERROR: the generated project does not use sbt ${expected_sbt_major}.x:" >&2
  cat project/build.properties >&2
  exit 1
fi

if grep -rn '%%%' --include='*.scala' --include='*.sbt' . ; then
  echo "ERROR: the generated project uses %%%, which sbt ${expected_sbt_major} does not have." >&2
  exit 1
fi

git init -q

# Ignore the global Git ignore file of the user, so that only the generated .gitignore applies.
git_status() {
  git -c core.excludesFile=/dev/null status --porcelain --untracked-files=all "$@"
}

if [ ! -f .gitignore ]; then
  echo "ERROR: the generated project has no .gitignore." >&2
  exit 1
fi

ignored_files="$(git_status --ignored | grep '^!!' || true)"
if [ -n "$ignored_files" ]; then
  echo "ERROR: the generated .gitignore ignores files of the template:" >&2
  echo "$ignored_files" >&2
  exit 1
fi

status_before_build="$(git_status)"
sbt_log="$work_dir/sbt.log"
sbt -batch "test; scalafmtSbtCheck; scalafmtCheckAll" 2>&1 | tee "$sbt_log"

if grep -q 'Deprecation Warning' "$sbt_log"; then
  echo "ERROR: the generated build uses an API that sbt ${expected_sbt_major} deprecates. See $sbt_log" >&2
  exit 1
fi

if grep -q 'several versions of the Scala standard library' "$sbt_log"; then
  echo "ERROR: the classpath of the generated build has more than one Scala standard library. Check it with sbt \"reload plugins; dependencyTree\". See $sbt_log" >&2
  exit 1
fi

status_after_build="$(git_status)"
if [ "$status_before_build" != "$status_after_build" ]; then
  echo "ERROR: git status shows files that the build made or changed. Add them to the .gitignore of the template:" >&2
  diff <(echo "$status_before_build") <(echo "$status_after_build") >&2 || true
  exit 1
fi
