#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
POLICY_DIR="${REPO_ROOT}/policies/terraform"
KEEP_TMP="${KEEP_TMP:-false}"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/policy-gate.XXXXXX")"
FAILED=0

cleanup() {
  if [[ "${FAILED}" -ne 0 || "${KEEP_TMP}" == "true" ]]; then
    echo ">>> Retaining temporary artifacts at: ${TMP_DIR}"
  else
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

run_fixture() {
  local name="$1"
  local fixture_dir="$2"
  local expect_exit="$3" # 0 = must pass, 1 = must fail

  local work_dir="${TMP_DIR}/${name}"
  local plan_bin="${work_dir}/tfplan"
  local plan_json="${work_dir}/plan.json"
  local conftest_out="${work_dir}/conftest.txt"

  mkdir -p "${work_dir}"
  cp -R "${fixture_dir}/." "${work_dir}/"

  echo "=== [${name}] Running terraform init & plan ==="
  terraform -chdir="${work_dir}" init -backend=false -input=false >/dev/null
  terraform -chdir="${work_dir}" plan -refresh=false -input=false -out="${plan_bin}" >/dev/null
  terraform -chdir="${work_dir}" show -json "${plan_bin}" > "${plan_json}"

  echo "=== [${name}] Running conftest test ==="
  set +e
  conftest test "${plan_json}" --policy "${POLICY_DIR}" --no-color > "${conftest_out}" 2>&1
  local rc=$?
  set -e

  cat "${conftest_out}"

  if [[ "${expect_exit}" -eq 0 && "${rc}" -ne 0 ]]; then
    echo "ERROR: Fixture '${name}' was expected to PASS, but failed (exit ${rc})."
    FAILED=1
  elif [[ "${expect_exit}" -eq 1 && "${rc}" -eq 0 ]]; then
    echo "ERROR: Fixture '${name}' was expected to FAIL, but unexpectedly passed."
    FAILED=1
  else
    echo "OK: Fixture '${name}' matched expected result (exit ${rc})."
  fi
}

run_fixture "good-s3" "${REPO_ROOT}/fixtures/good-s3" 0
run_fixture "bad-s3"  "${REPO_ROOT}/fixtures/bad-s3"  1

exit "${FAILED}"