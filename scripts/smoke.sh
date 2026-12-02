#!/usr/bin/env bash
#
# Verification suite — runs INSIDE the container (see run.sh).
# Fast by default; `--full` adds the collection install round-trip.
# We are already in a container, so ansible-test runs WITHOUT --docker.
#
set -uo pipefail

FULL=0
[ "${1:-}" = "--full" ] && FULL=1

pass=0
fail=0
section() { printf '\n=== %s ===\n' "$1"; }
ok()   { printf '  ok:   %s\n' "$1"; pass=$((pass + 1)); }
no()   { printf '  FAIL: %s\n' "$1"; fail=$((fail + 1)); }
skip() { printf '  skip: %s\n' "$1"; }

# --- collection builds --------------------------------------------------------
section "collection builds"
if ansible-galaxy collection build --force --output-path /tmp >/tmp/build.log 2>&1; then
    ok "ansible-galaxy collection build"
else
    no "ansible-galaxy collection build"
    tail -30 /tmp/build.log
fi

# --- sanity -------------------------------------------------------------------
section "ansible-test sanity"
if ansible-test sanity --color >/tmp/sanity.log 2>&1; then
    ok "ansible-test sanity"
else
    no "ansible-test sanity"
    tail -40 /tmp/sanity.log
fi

# --- units (only if tests exist) ---------------------------------------------
section "ansible-test units"
if ls tests/unit/plugins/modules/test_*.py >/dev/null 2>&1; then
    # Erase old coverage data before running tests
    ansible-test coverage erase >/dev/null 2>&1 || true

    if ansible-test units --color --coverage >/tmp/units.log 2>&1; then
        ok "ansible-test units"
    else
        no "ansible-test units"
        tail -40 /tmp/units.log
    fi

    # Generate coverage report (show missing lines for gaps)
    section "coverage report"
    if ansible-test coverage report --show-missing --include 'plugins/*' >/tmp/coverage.log 2>&1; then
        # Show the full report
        cat /tmp/coverage.log

        # Check if we hit the minimum threshold (extract from report)
        # The report ends with: TOTAL <stmts> <miss> <cover>%
        coverage_pct=$(grep '^TOTAL' /tmp/coverage.log | awk '{print $NF}' | tr -d '%')
        if [ -n "${coverage_pct}" ]; then
            # Use bc for float comparison; fall back to integer if bc is unavailable
            threshold=90
            if command -v bc >/dev/null 2>&1; then
                if [ "$(echo "${coverage_pct} >= ${threshold}" | bc)" -eq 1 ]; then
                    ok "coverage ≥ ${threshold}% (${coverage_pct}%)"
                else
                    no "coverage < ${threshold}% (${coverage_pct}%)"
                fi
            else
                # Integer comparison (90.5 -> 90)
                coverage_int=${coverage_pct%.*}
                if [ "${coverage_int}" -ge "${threshold}" ]; then
                    ok "coverage ≥ ${threshold}% (~${coverage_int}%)"
                else
                    no "coverage < ${threshold}% (~${coverage_int}%)"
                fi
            fi
        else
            no "coverage report has no TOTAL line (failing closed)"
        fi
    else
        no "ansible-test coverage report failed (failing closed)"
        cat /tmp/coverage.log 2>/dev/null || true
    fi
else
    skip "no unit tests yet (add tests/unit/plugins/modules/test_*.py)"
fi

# --- full: collection install round-trip -------------------------------------
if [ "${FULL}" -eq 1 ]; then
    section "collection install round-trip"
    shopt -s nullglob
    tarballs=(/tmp/*assisted_installer-*.tar.gz)
    shopt -u nullglob
    tarball="${tarballs[0]:-}"
    if [ -n "${tarball}" ] && \
       ansible-galaxy collection install "${tarball}" -p /tmp/collections --force >/tmp/install.log 2>&1; then
        ok "ansible-galaxy collection install"
    else
        no "ansible-galaxy collection install"
        tail -30 /tmp/install.log 2>/dev/null || true
    fi
fi

printf '\npassed: %s failed: %s\n' "${pass}" "${fail}"
[ "${fail}" -eq 0 ]
