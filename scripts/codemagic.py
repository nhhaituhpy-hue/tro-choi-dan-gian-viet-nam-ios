#!/usr/bin/env python3
"""
Smart multi-account iOS build orchestrator for DanGianViet:
- Supports multiple Codemagic API keys (e.g. account 1 + account 2 = 500 free min/month; 250 min/account!).
- Tracks monthly Codemagic macOS build minutes per account via Codemagic REST API (current UTC month).
- Automatically selects the first account under the free-tier safety cap (default: 235/250 min/account),
  auto-registers the public GitHub repo on new accounts if needed, and fails over across accounts on quota errors.
- When ALL Codemagic accounts reach the cap (or return quota/limit errors), automatically falls back to
  GitHub Actions (`gh workflow run` + `gh run watch` + `gh run download`)!

Configure 1 or more keys in git-ignored `.codemagic.local` (or env vars):
  CODEMAGIC_API_KEY=<account_1_key>
  CODEMAGIC_API_KEY_2=<account_2_key>
  # Or named keys:
  # CODEMAGIC_API_KEY_VO=<account_2_key>

Usage:
  python scripts/codemagic.py check
  python scripts/codemagic.py usage
  python scripts/codemagic.py build [--workflow ios-fast-ipa] [--branch main] [--max-minutes 235]
"""

import argparse
import datetime
import json
import math
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request

API_BASE = "https://api.codemagic.io"
REPO_HINT = "tro-choi-dan-gian-viet-nam-ios"
REPO_URL = "https://github.com/nhhaituhpy-hue/tro-choi-dan-gian-viet-nam-ios.git"
GH_WORKFLOW_FILE = "build-ios.yml"
DEFAULT_FREE_LIMIT_MINUTES = 250
DEFAULT_SAFE_CAP_MINUTES = 235  # Keep 15-min safety buffer inside 250 free min/month per account (Mac mini M2 limit)


def repo_root() -> str:
    return os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_accounts():
    """
    Returns ordered list of `(label, api_key)` tuples from env vars and `.codemagic.local`.
    Deduplicates identical keys while preserving priority order.
    """
    entries = []
    seen_keys = set()

    def add_entry(label: str, key: str):
        k = key.strip().strip('"').strip("'")
        if k and k not in seen_keys:
            seen_keys.add(k)
            entries.append((label, k))

    # 1. Read from `.codemagic.local` in file order (keeps exact user priority!)
    local_file = os.path.join(repo_root(), ".codemagic.local")
    if os.path.isfile(local_file):
        unnamed_idx = 1
        with open(local_file, "r", encoding="utf-8") as f:
            for raw_line in f:
                line = raw_line.strip()
                if not line or line.startswith("#"):
                    continue
                if "=" in line:
                    name, val = line.split("=", 1)
                    name = name.strip()
                    if name.upper().startswith("CODEMAGIC_API_KEY"):
                        suffix = name[len("CODEMAGIC_API_KEY"):].lstrip("_")
                        label = f"Account #{suffix or '1'}"
                        add_entry(label, val)
                else:
                    add_entry(f"Account #{unnamed_idx}", line)
                    unnamed_idx += 1

    # 2. Also pick up any CODEMAGIC_API_KEY* env vars not already present
    env_keys = sorted(
        k for k in os.environ.keys() if k.upper().startswith("CODEMAGIC_API_KEY")
    )
    for k in env_keys:
        suffix = k[len("CODEMAGIC_API_KEY"):].lstrip("_")
        label = f"Env #{suffix or '1'}"
        add_entry(label, os.environ.get(k, ""))

    return entries


def api_request(method: str, path: str, api_key: str, body=None, allow_http_error: bool = False):
    url = path if path.startswith("http") else f"{API_BASE}{path}"
    data = json.dumps(body).encode("utf-8") if body is not None else None
    headers = {
        "x-auth-token": api_key,
        "Accept": "application/json",
    }
    if data is not None:
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            raw = resp.read().decode("utf-8")
            return resp.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="replace")
        if allow_http_error:
            return e.code, {"error": err_body}
        print(f"HTTP {e.code} on {method} {url}: {err_body}", file=sys.stderr)
        sys.exit(1)


def find_app(api_key: str, explicit_app_id: str = None):
    code, data = api_request("GET", "/apps", api_key, allow_http_error=True)
    if code != 200:
        return None, [], code, data
    apps = data.get("applications", data if isinstance(data, list) else [])
    if explicit_app_id:
        for app in apps:
            if app.get("_id") == explicit_app_id:
                return app, apps, 200, data
        return None, apps, 200, data
    for app in apps:
        name = str(app.get("appName", "")).lower()
        repo = str(app.get("repository", {}).get("htmlUrl", "")).lower()
        if REPO_HINT in name or REPO_HINT in repo or "dangianviet" in name:
            return app, apps, 200, data
    return None, apps, 200, data


def ensure_app_registered(label: str, api_key: str, explicit_app_id: str = None):
    app, _, code, err = find_app(api_key, explicit_app_id)
    if code != 200:
        return None, code, err
    if app:
        return app, 200, {}
    if explicit_app_id:
        return None, 404, {"error": f"appId {explicit_app_id} not found"}

    print(f"[{label}] Repo '{REPO_HINT}' not added yet -> auto-registering via POST /apps ...")
    p_code, p_res = api_request(
        "POST",
        "/apps",
        api_key,
        body={"repositoryUrl": REPO_URL, "projectType": "ios-app"},
        allow_http_error=True,
    )
    if p_code != 200:
        return None, p_code, p_res
    created = p_res.get("application")
    if created and created.get("_id"):
        print(f"[{label}] Registered appId={created['_id']}")
        return created, 200, {}
    return None, p_code, p_res


def parse_iso_utc(ts: str):
    if not ts:
        return None
    try:
        return datetime.datetime.fromisoformat(ts.replace("Z", "+00:00"))
    except ValueError:
        return None


def compute_monthly_minutes(api_key: str):
    """Sum rounded-up build minutes across all Codemagic builds in the current UTC month."""
    now = datetime.datetime.now(datetime.timezone.utc)
    month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)

    status, data = api_request("GET", "/builds", api_key, allow_http_error=True)
    if status != 200:
        return None, 0

    builds = data.get("builds", data if isinstance(data, list) else [])
    total_minutes = 0.0
    count_this_month = 0

    for b in builds:
        started = parse_iso_utc(b.get("startedAt") or b.get("createdAt"))
        if not started or started < month_start:
            continue
        finished = parse_iso_utc(b.get("finishedAt")) or now
        secs = max(0.0, (finished - started).total_seconds())
        mins = math.ceil(secs / 60.0) if secs > 0 else 0
        total_minutes += mins
        count_this_month += 1

    return total_minutes, count_this_month


def download_artifact(url: str, api_key: str, out_path: str):
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    req = urllib.request.Request(url, headers={"x-auth-token": api_key})
    with urllib.request.urlopen(req, timeout=300) as resp, open(out_path, "wb") as out:
        while True:
            chunk = resp.read(1024 * 256)
            if not chunk:
                break
            out.write(chunk)


def run_github_actions_fallback(branch: str):
    print(f"\n[Fallback -> GitHub Actions] Triggering {GH_WORKFLOW_FILE} on branch '{branch}'...")
    subprocess.run(
        ["gh", "workflow", "run", GH_WORKFLOW_FILE, "--ref", branch],
        cwd=repo_root(),
        check=True,
    )
    time.sleep(5)
    out = subprocess.check_output(
        ["gh", "run", "list", "--workflow", GH_WORKFLOW_FILE, "--branch", branch, "--limit", "1", "--json", "databaseId"],
        cwd=repo_root(),
        text=True,
    )
    runs = json.loads(out)
    if not runs:
        print("ERROR: Could not locate triggered GitHub Actions run.", file=sys.stderr)
        sys.exit(1)
    run_id = str(runs[0]["databaseId"])
    print(f"[GitHub Actions] Watching run #{run_id}...")
    subprocess.run(["gh", "run", "watch", run_id, "--exit-status"], cwd=repo_root(), check=True)

    dist_dir = os.path.join(repo_root(), "dist")
    os.makedirs(dist_dir, exist_ok=True)
    out_ipa = os.path.join(dist_dir, "DanGianViet-unsigned.ipa")
    if os.path.exists(out_ipa):
        os.remove(out_ipa)

    print(f"[GitHub Actions] Downloading DanGianViet-unsigned-ipa -> {dist_dir} ...")
    subprocess.run(
        ["gh", "run", "download", run_id, "-n", "DanGianViet-unsigned-ipa", "-D", dist_dir],
        cwd=repo_root(),
        check=True,
    )
    size_mb = os.path.getsize(out_ipa) / (1024 * 1024)
    print(f"Done (via GitHub Actions)! Saved {out_ipa} ({size_mb:.2f} MB)")


def cmd_check(accounts, max_minutes: int, auto_register: bool = False):
    if not accounts:
        print("ERROR: No CODEMAGIC_API_KEY configured (set env var or add to .codemagic.local).", file=sys.stderr)
        sys.exit(2)

    print(f"Found {len(accounts)} Codemagic account(s) configured:\n")
    total_used = 0.0
    total_cap = max_minutes * len(accounts)
    total_free = DEFAULT_FREE_LIMIT_MINUTES * len(accounts)

    for label, api_key in accounts:
        app, apps, code, err = find_app(api_key)
        if code != 200:
            print(f"  [{label}] AUTH FAILED (HTTP {code}): {err}")
            continue
        if not app and auto_register:
            app, _, _ = ensure_app_registered(label, api_key)
        used, count = compute_monthly_minutes(api_key)
        used_val = used if used is not None else 0.0
        total_used += used_val
        app_str = f"appId={app.get('_id')}" if app else "repo not added yet (will auto-add on build)"
        status_str = "READY" if used_val < max_minutes else "CAP REACHED (skip -> next)"
        print(f"  [{label}] {status_str} | {used_val:.0f}/{DEFAULT_FREE_LIMIT_MINUTES} min ({count} builds) | {len(apps)} app(s) | {app_str}")

    remaining_cap = max(0.0, total_cap - total_used)
    print(
        f"\nCombined Codemagic pool: {total_used:.0f} / {total_free} free min "
        f"(safe cap: {total_cap} min, remaining before GitHub Actions fallback: {remaining_cap:.0f} min)"
    )


def cmd_build(accounts, workflow: str, branch: str, max_minutes: int, app_id: str = None, no_fallback: bool = False):
    if not accounts:
        if no_fallback:
            print("ERROR: No CODEMAGIC_API_KEY configured.", file=sys.stderr)
            sys.exit(2)
        print("No Codemagic accounts configured -> falling back to GitHub Actions.")
        run_github_actions_fallback(branch)
        return

    chosen = None
    build_id = None
    target_app_id = None

    for label, api_key in accounts:
        used, count = compute_monthly_minutes(api_key)
        if used is not None:
            print(f"[{label}] Monthly usage: {used:.0f} / {DEFAULT_FREE_LIMIT_MINUTES} min ({count} builds), cap = {max_minutes} min")
            if used >= max_minutes:
                print(f"[{label}] Cap reached ({used:.0f} >= {max_minutes} min) -> trying next account...")
                continue

        app, a_code, a_err = ensure_app_registered(label, api_key, app_id)
        if not app:
            print(f"[{label}] Could not access/register app (HTTP {a_code}: {a_err}) -> trying next account...")
            continue

        candidate_app_id = app["_id"]
        print(f"[{label}] Triggering Codemagic build: appId={candidate_app_id}, workflow={workflow}, branch={branch}")
        http_code, res = api_request(
            "POST",
            "/builds",
            api_key,
            body={"appId": candidate_app_id, "workflowId": workflow, "branch": branch},
            allow_http_error=True,
        )

        if http_code == 200 and res.get("buildId"):
            chosen = (label, api_key)
            build_id = res["buildId"]
            target_app_id = candidate_app_id
            break

        err_text = str(res.get("error", res)).lower()
        quota_or_auth = http_code in (401, 402, 403, 429) or any(
            k in err_text for k in ("minute", "quota", "limit", "billing", "credit", "payment")
        )
        if quota_or_auth:
            print(f"[{label}] Returned HTTP {http_code} (quota/auth) -> trying next account...")
            continue

        print(f"[{label}] Trigger failed (HTTP {http_code}): {res}", file=sys.stderr)
        sys.exit(1)

    if not chosen:
        if no_fallback:
            print("STOP: All Codemagic accounts reached cap or failed (--no-fallback set).", file=sys.stderr)
            sys.exit(3)
        print("All Codemagic accounts unavailable or at free cap -> switching automatically to GitHub Actions!")
        run_github_actions_fallback(branch)
        return

    label, api_key = chosen
    print(f"[{label}] Build started on Codemagic! buildId={build_id}")
    print(f"Dashboard: https://codemagic.io/app/{target_app_id}/build/{build_id}")

    last_status = None
    while True:
        _, info = api_request("GET", f"/builds/{build_id}", api_key)
        build = info.get("build", info)
        status = build.get("status", "unknown")
        if status != last_status:
            print(f"[{label}] Status: {status}", flush=True)
            last_status = status
        if status in ("finished", "failed", "canceled", "timeout"):
            break
        time.sleep(8)

    if status != "finished":
        print(f"[{label}] Codemagic build ended with status: {status}", file=sys.stderr)
        for step in build.get("buildActions", []):
            if step.get("status") == "failed":
                print(f"Failed step: {step.get('name')} | logUrl={step.get('logUrl')}", file=sys.stderr)
        sys.exit(1)

    artefacts = build.get("artefacts", [])
    ipa = next((a for a in artefacts if str(a.get("name", "")).endswith(".ipa")), None)
    if not ipa:
        print("Build succeeded, but no .ipa artifact found!", file=sys.stderr)
        sys.exit(1)

    out_path = os.path.join(repo_root(), "dist", "DanGianViet-unsigned.ipa")
    print(f"[{label}] Downloading {ipa.get('name')} -> {out_path} ...")
    download_artifact(ipa["url"], api_key, out_path)
    size_mb = os.path.getsize(out_path) / (1024 * 1024)
    print(f"Done (via Codemagic {label})! Saved {out_path} ({size_mb:.2f} MB)")


def main():
    parser = argparse.ArgumentParser(description="Multi-account Codemagic + GitHub Actions auto-fallback iOS build helper")
    sub = parser.add_subparsers(dest="cmd", required=True)

    c = sub.add_parser("check", help="Verify all API keys, apps, and monthly minutes per account")
    c.add_argument("--max-minutes", type=int, default=DEFAULT_SAFE_CAP_MINUTES)
    c.add_argument("--register", action="store_true", help="Auto-register repo on any account missing it")

    u = sub.add_parser("usage", help="Alias for check: show monthly build minutes across all accounts")
    u.add_argument("--max-minutes", type=int, default=DEFAULT_SAFE_CAP_MINUTES)

    b = sub.add_parser("build", help="Build via first Codemagic account under cap, else auto-fallback to GitHub Actions")
    b.add_argument("--workflow", default="ios-fast-ipa", choices=["ios-fast-ipa", "ios-test-and-ipa"])
    b.add_argument("--branch", default="main")
    b.add_argument("--app-id", default=None)
    b.add_argument("--max-minutes", type=int, default=DEFAULT_SAFE_CAP_MINUTES)
    b.add_argument("--no-fallback", action="store_true", help="Do not fallback to GitHub Actions")

    args = parser.parse_args()
    accounts = load_accounts()
    if args.cmd == "check":
        cmd_check(accounts, args.max_minutes, auto_register=args.register)
    elif args.cmd == "usage":
        cmd_check(accounts, args.max_minutes, auto_register=False)
    elif args.cmd == "build":
        cmd_build(accounts, args.workflow, args.branch, args.max_minutes, args.app_id, args.no_fallback)


if __name__ == "__main__":
    main()
