#!/usr/bin/env python3
"""Push store credentials from CI secrets into RevenueCat (API v2).

Reads secrets only from environment variables injected by GitHub Actions.
Never prints secret values; only presence booleans, lengths, HTTP status
codes, RevenueCat *_configured flags and product identifiers.
Manual workflow only. Does not submit anything to any store.
"""
import json
import os
import re
import sys
import urllib.error
import urllib.request

PROJECT_ID = os.environ.get("REVENUECAT_PROJECT_ID", "proj6304b707")
BUNDLE_ID = os.environ.get("BUNDLE_ID", "com.roidnet.ehliyetsinav")
PACKAGE_NAME = os.environ.get("PACKAGE_NAME", "com.roidnet.ehliyetsinav")
BASE = "https://api.revenuecat.com/v2"

SECRET_VALUES = []


def env(name):
    value = os.environ.get(name, "").strip()
    if value:
        SECRET_VALUES.append(value)
    return value


def scrub(text):
    out = str(text)
    for value in SECRET_VALUES:
        if len(value) >= 8:
            out = out.replace(value, "<redacted>")
    # Belt and braces: redact PEM bodies and long token-looking strings.
    out = re.sub(r"-----BEGIN[^-]+-----.*?-----END[^-]+-----", "<redacted-pem>", out, flags=re.S)
    return out[:1500]


def normalize_pem(raw, label):
    """Accept PEM as-is, with literal \\n, quoted, or bare base64 body."""
    value = raw.strip().strip('"').strip("'").strip()
    value = value.replace("\\r\\n", "\n").replace("\\n", "\n").replace("\r\n", "\n")
    if "BEGIN" not in value:
        body = re.sub(r"\s+", "", value)
        if not re.fullmatch(r"[A-Za-z0-9+/=]+", body or ""):
            raise SystemExit(f"{label}: not PEM and not base64 body (len={len(raw)})")
        lines = [body[i:i + 64] for i in range(0, len(body), 64)]
        value = "-----BEGIN PRIVATE KEY-----\n" + "\n".join(lines) + "\n-----END PRIVATE KEY-----\n"
    else:
        # Reflow the base64 body so stray spaces / one-line PEMs parse.
        match = re.search(r"-----BEGIN ([A-Z ]+)-----(.*?)-----END \1-----", value, flags=re.S)
        if not match:
            raise SystemExit(f"{label}: malformed PEM framing (len={len(raw)})")
        kind, body = match.group(1).strip(), re.sub(r"\s+", "", match.group(2))
        lines = [body[i:i + 64] for i in range(0, len(body), 64)]
        value = f"-----BEGIN {kind}-----\n" + "\n".join(lines) + f"\n-----END {kind}-----\n"
    try:
        from cryptography.hazmat.primitives.serialization import load_pem_private_key
        load_pem_private_key(value.encode(), password=None)
    except Exception as exc:  # noqa: BLE001 - report type only, never the key
        raise SystemExit(f"{label}: PEM does not load as a private key ({type(exc).__name__})")
    print(f"{label}: present, PEM loads OK, normalized_len={len(value)}")
    return value


def request(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(
        BASE + path, data=data, method=method,
        headers={
            "Authorization": "Bearer " + env("REVENUECAT_DEV_KEY"),
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return resp.status, json.loads(resp.read().decode() or "{}")
    except urllib.error.HTTPError as exc:
        raw = exc.read().decode("utf-8", "replace")
        try:
            parsed = json.loads(raw)
        except json.JSONDecodeError:
            parsed = {"raw": raw}
        return exc.code, parsed


def flags(app):
    out = {}
    for section in ("app_store", "play_store"):
        for key, value in (app.get(section) or {}).items():
            if key.endswith("_configured") or "vendor" in key:
                out[f"{section}.{key}"] = value
    return out


def list_apps():
    status, data = request("GET", f"/projects/{PROJECT_ID}/apps?limit=100")
    print(f"GET apps -> {status}")
    if status >= 400:
        raise SystemExit("list apps failed: " + scrub(data))
    return data.get("items", [])


def find_app(apps, app_type, section, id_field, wanted):
    for app in apps:
        if app.get("type") == app_type and (app.get(section) or {}).get(id_field) == wanted:
            return app
    for app in apps:
        if app.get("type") == app_type:
            return app
    return None


def summarize_catalog():
    for resource in ("products", "entitlements", "offerings"):
        status, data = request("GET", f"/projects/{PROJECT_ID}/{resource}?limit=100")
        items = data.get("items", []) if status < 400 else []
        ids = sorted(
            str(i.get("store_identifier") or i.get("lookup_key") or i.get("id"))
            for i in items
        )
        print(f"GET {resource} -> {status} count={len(items)} ids={ids}")


def main():
    if not env("REVENUECAT_DEV_KEY"):
        raise SystemExit("REVENUECAT_DEV_KEY secret is empty/missing")

    apps = list_apps()
    ios = find_app(apps, "app_store", "app_store", "bundle_id", BUNDLE_ID)
    play = find_app(apps, "play_store", "play_store", "package_name", PACKAGE_NAME)
    if not ios:
        raise SystemExit("no app_store app found in RevenueCat project")
    print(f"BEFORE ios app id={ios.get('id')} flags={flags(ios)}")
    if play:
        print(f"BEFORE play app id={play.get('id')} flags={flags(play)}")
    else:
        print("BEFORE play app: NOT FOUND")

    asc_key = normalize_pem(env("ASC_KEY_P8"), "ASC_KEY_P8")
    sub_key = normalize_pem(env("ASC_SUBSCRIPTION_KEY_P8"), "ASC_SUBSCRIPTION_KEY_P8")
    app_store = {
        "bundle_id": BUNDLE_ID,
        "app_store_connect_api_key": asc_key,
        "app_store_connect_api_key_id": env("ASC_KEY_ID"),
        "app_store_connect_api_key_issuer": env("ASC_ISSUER_ID"),
        "subscription_private_key": sub_key,
        "subscription_key_id": env("ASC_SUBSCRIPTION_KEY_ID"),
        "subscription_key_issuer": env("ASC_SUBSCRIPTION_ISSUER_ID"),
    }
    vendor = env("ASC_VENDOR_NUMBER") or env("APP_STORE_CONNECT_VENDOR_NUMBER")
    if vendor:
        app_store["app_store_connect_vendor_number"] = vendor
        print("vendor number: present, will push")
    else:
        print("vendor number: absent, skipping (known pending item)")
    missing = [k for k, v in app_store.items() if not v]
    if missing:
        raise SystemExit(f"missing required values for: {missing}")

    status, data = request(
        "POST", f"/projects/{PROJECT_ID}/apps/{ios['id']}", {"app_store": app_store}
    )
    print(f"POST update ios app -> {status}")
    if status >= 400:
        raise SystemExit("update ios app failed: " + scrub(data))

    # Play credentials only if not already configured.
    play_flag = (play.get("play_store") or {}).get(
        "play_service_account_credentials_configured") if play else None
    if play and play_flag is not True:
        sa_raw = env("PLAY_SA_JSON")
        if not sa_raw:
            print("play SA: flag not true but PLAY_SA_JSON empty, skipping")
        else:
            try:
                sa = json.loads(sa_raw)
                assert sa.get("type") == "service_account" and sa.get("private_key")
            except Exception as exc:  # noqa: BLE001
                raise SystemExit(f"PLAY_SA_JSON is not a service-account JSON ({type(exc).__name__})")
            print(f"play SA: present, valid service-account JSON, len={len(sa_raw)}")
            status, data = request(
                "POST", f"/projects/{PROJECT_ID}/apps/{play['id']}",
                {"play_store": {"package_name": PACKAGE_NAME,
                                "play_service_account_credentials_json": sa_raw}},
            )
            print(f"POST update play app -> {status}")
            if status >= 400:
                raise SystemExit("update play app failed: " + scrub(data))
    elif play:
        print("play SA: already configured, not re-pushing")

    # App Store Server Notifications via the just-saved ASC key (best effort,
    # no overwrite: a 409 means another URL is already set in ASC).
    for environment in ("production", "sandbox"):
        status, data = request(
            "POST",
            f"/projects/{PROJECT_ID}/apps/{ios['id']}/actions/configure_app_store_server_notifications",
            {"environment": environment, "overwrite": False},
        )
        print(f"configure ASN {environment} -> {status} {scrub(data) if status >= 400 else 'ok'}")

    apps = list_apps()
    ios = find_app(apps, "app_store", "app_store", "bundle_id", BUNDLE_ID)
    play = find_app(apps, "play_store", "play_store", "package_name", PACKAGE_NAME)
    ios_flags, play_flags = flags(ios), (flags(play) if play else {})
    print(f"AFTER ios flags={ios_flags}")
    print(f"AFTER play flags={play_flags}")
    summarize_catalog()

    ok = (
        ios_flags.get("app_store.app_store_connect_api_key_configured") is True
        and ios_flags.get("app_store.subscription_key_configured") is True
        and play_flags.get("play_store.play_service_account_credentials_configured") is True
        and str(ios_flags.get("app_store.app_store_connect_vendor_number")) == "91129713"
    )
    print("RESULT:", "ALL CREDENTIAL FLAGS TRUE" if ok else "FLAGS NOT ALL TRUE")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
