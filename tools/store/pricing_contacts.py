#!/usr/bin/env python3
"""Store pricing + contact links for ehliyetsinav (manual workflow).

Competitor-based best-value prices (USD, both stores aligned):
weekly 1.99, monthly 3.99, yearly 19.99, welcome yearly 14.99,
remove_ads 4.99. Play regional prices come from Play's own
convertRegionPrices; Apple territories from price-point equalizations.
Also sets Play contact phone/website and Apple privacy URL + review
contact phone. Secret values are never printed. Submits nothing.
Usage: pricing_contacts.py inspect|apply
"""
import json
import os
import sys
import time
from datetime import date, timedelta

import jwt
import requests
from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

MODE = sys.argv[1] if len(sys.argv) > 1 else "inspect"
PKG = "com.roidnet.ehliyetsinav"
PHONE = "+905510185488"
PRIVACY = "https://roidnet.com/links/app-privacy.html"
# Local TR prices (main market): scaled from the previous TR prices by the
# USD change, NOT Play/Apple FX conversion (which raised TRY prices).
TARGET_TRY = {
    "pro_weekly": 79.99,
    "pro_monthly": 119.99,
    "pro_yearly": 449.99,
    "pro_yrdisc": 329.99,
    "remove_ads": 199.99,
}
TARGET_USD = {
    "pro_weekly": 1.99,
    "pro_monthly": 3.99,
    "pro_yearly": 19.99,
    "pro_yrdisc": 14.99,
    "remove_ads": 4.99,
}


def money_usd(amount):
    units = int(amount)
    return {"currencyCode": "USD", "units": str(units),
            "nanos": int(round((amount - units) * 1e9))}


def fmt_price(p):
    if not p:
        return None
    return f"{p.get('currencyCode')} {p.get('units', '0')}.{int(p.get('nanos', 0)) // 10000000:02d}"


# ---------------- Google Play ----------------
def play():
    creds = service_account.Credentials.from_service_account_file(
        "play-sa.json",
        scopes=["https://www.googleapis.com/auth/androidpublisher"])
    s = AuthorizedSession(creds)
    base = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"

    def convert(amount):
        r = s.post(base + "/pricing:convertRegionPrices",
                   json={"price": money_usd(amount)})
        print("convertRegionPrices", amount, "->", r.status_code)
        r.raise_for_status()
        data = r.json()
        out = {code: v["price"] for code, v in
               (data.get("convertedRegionPrices") or {}).items()}
        other = (data.get("convertedOtherRegionsPrice") or {}).get("price")
        version = data.get("regionVersion") or data.get("regionsVersion")
        if isinstance(version, dict):
            version = version.get("version")
        print("convert keys", sorted(data.keys()), "regionsVersion", version)
        return out, other, version

    # Contact details inside an edit, committed only in apply mode.
    r = s.post(base + "/edits", json={})
    print("play edit insert ->", r.status_code)
    r.raise_for_status()
    edit = r.json()["id"]
    r = s.get(f"{base}/edits/{edit}/details")
    details = r.json() if r.status_code == 200 else {}
    print("PLAY details before:", {k: details.get(k) for k in
          ("defaultLanguage", "contactEmail", "contactPhone", "contactWebsite")})
    if MODE == "apply":
        details.update({"contactPhone": PHONE, "contactWebsite": PRIVACY,
                        "contactEmail": details.get("contactEmail") or "info@roidnet.com"})
        r = s.put(f"{base}/edits/{edit}/details", json=details)
        print("play details update ->", r.status_code)
        r.raise_for_status()
        r = s.post(f"{base}/edits/{edit}:commit")
        print("play edit commit ->", r.status_code)
        r.raise_for_status()
    else:
        s.delete(f"{base}/edits/{edit}")

    r = s.get(base + "/subscriptions")
    print("play subscriptions ->", r.status_code)
    r.raise_for_status()
    for sub in r.json().get("subscriptions", []):
        pid = sub["productId"].rsplit(".", 1)[-1]
        for plan in sub.get("basePlans", []):
            cfgs = {c["regionCode"]: c for c in plan.get("regionalConfigs", [])}
            print(f"PLAY {pid} plan={plan.get('basePlanId')} regions={len(cfgs)}"
                  f" US={fmt_price((cfgs.get('US') or {}).get('price'))}"
                  f" TR={fmt_price((cfgs.get('TR') or {}).get('price'))}"
                  f" targetUSD={TARGET_USD.get(pid)}")
        if MODE == "apply" and pid in TARGET_USD:
            prices, other, rver = convert(TARGET_USD[pid])
            for plan in sub.get("basePlans", []):
                for cfg in plan.get("regionalConfigs", []):
                    cfg["price"] = prices.get(cfg["regionCode"], other)
                    if cfg["regionCode"] == "TR":
                        cfg["price"] = {"currencyCode": "TRY",
                                        "units": str(int(TARGET_TRY[pid])),
                                        "nanos": 990000000}
            r = s.patch(f"{base}/subscriptions/{sub['productId']}",
                        params={"updateMask": "basePlans", "regionsVersion.version": rver}, json=sub)
            print(f"PLAY patch {pid} ->", r.status_code,
                  "" if r.status_code < 300 else r.text[:400])
            r.raise_for_status()

    r = s.get(base + "/oneTimeProducts")
    print("play oneTimeProducts ->", r.status_code)
    r.raise_for_status()
    for otp in r.json().get("oneTimeProducts", []):
        pid = otp["productId"].rsplit(".", 1)[-1]
        for opt in otp.get("purchaseOptions", []):
            cfgs = {c["regionCode"]: c for c in
                    opt.get("regionalPricingAndAvailabilityConfigs", [])}
            print(f"PLAY {pid} option={opt.get('purchaseOptionId')} regions={len(cfgs)}"
                  f" US={fmt_price((cfgs.get('US') or {}).get('price'))}"
                  f" TR={fmt_price((cfgs.get('TR') or {}).get('price'))}"
                  f" targetUSD={TARGET_USD.get(pid)}")
        if MODE == "apply" and pid in TARGET_USD:
            prices, other, rver = convert(TARGET_USD[pid])
            for opt in otp.get("purchaseOptions", []):
                for cfg in opt.get("regionalPricingAndAvailabilityConfigs", []):
                    cfg["price"] = prices.get(cfg["regionCode"], other)
                    if cfg["regionCode"] == "TR":
                        cfg["price"] = {"currencyCode": "TRY",
                                        "units": str(int(TARGET_TRY[pid])),
                                        "nanos": 990000000}
            r = s.post(f"{base}/oneTimeProducts:batchUpdate",
                       json={"requests": [{"oneTimeProduct": otp,
                                           "updateMask": "purchaseOptions",
                                           "regionsVersion": {"version": rver}}]})
            print(f"PLAY patch {pid} ->", r.status_code,
                  "" if r.status_code < 300 else r.text[:400])
            r.raise_for_status()


# ---------------- App Store Connect ----------------
class Asc:
    def __init__(self):
        self.key = os.environ["ASC_KEY_P8"]
        self.kid = os.environ["ASC_KEY_ID"]
        self.iss = os.environ["ASC_ISSUER_ID"]

    def call(self, method, path, body=None, **params):
        now = int(time.time())
        token = jwt.encode(
            {"iss": self.iss, "iat": now, "exp": now + 900,
             "aud": "appstoreconnect-v1"},
            self.key, algorithm="ES256",
            headers={"kid": self.kid, "typ": "JWT"})
        r = requests.request(
            method, "https://api.appstoreconnect.apple.com" + path,
            headers={"Authorization": "Bearer " + token,
                     "Content-Type": "application/json"},
            params=params or None,
            data=None if body is None else json.dumps(body), timeout=60)
        data = r.json() if r.content else {}
        return r.status_code, data

    def all(self, path, **params):
        out, url, first = [], path, True
        while url:
            if first:
                status, data = self.call("GET", url, **params)
                first = False
            else:
                status, data = self.call("GET", url.replace(
                    "https://api.appstoreconnect.apple.com", ""))
            if status >= 300:
                raise RuntimeError(f"GET {path} -> {status} {str(data)[:300]}")
            out += data.get("data", [])
            url = (data.get("links") or {}).get("next")
        return out


def apple():
    asc = Asc()
    status, data = asc.call("GET", "/v1/apps",
                            **{"filter[bundleId]": PKG})
    app = data["data"][0]
    print("ASC app", app["id"], status)

    # Privacy URL on app-info localizations: exact canonical URL.
    for info in asc.all(f"/v1/apps/{app['id']}/appInfos"):
        for loc in asc.all(f"/v1/appInfos/{info['id']}/appInfoLocalizations"):
            cur = loc["attributes"].get("privacyPolicyUrl")
            print("ASC privacy", loc["attributes"].get("locale"), cur)
            if MODE == "apply" and cur != PRIVACY:
                st, _ = asc.call("PATCH", f"/v1/appInfoLocalizations/{loc['id']}",
                                 {"data": {"type": "appInfoLocalizations",
                                           "id": loc["id"],
                                           "attributes": {"privacyPolicyUrl": PRIVACY}}})
                print("  patch privacy ->", st)

    versions = asc.all(f"/v1/apps/{app['id']}/appStoreVersions",
                       **{"filter[platform]": "IOS", "limit": 5})
    for ver in versions:
        print("ASC version", ver["attributes"].get("versionString"),
              ver["attributes"].get("appStoreState"))
        for loc in asc.all(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations"):
            a = loc["attributes"]
            print("ASC vloc", a.get("locale"), "support=", a.get("supportUrl"),
                  "marketing=", a.get("marketingUrl"))
        st, detail = asc.call(
            "GET", f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
        print("ASC review detail ->", st,
              (detail.get("data") or {}).get("attributes"))
        if MODE == "apply" and st == 200 and detail.get("data"):
            did = detail["data"]["id"]
            st2, _ = asc.call("PATCH", f"/v1/appStoreReviewDetails/{did}",
                              {"data": {"type": "appStoreReviewDetails", "id": did,
                                        "attributes": {"contactPhone": PHONE}}})
            print("  patch review contactPhone ->", st2)

    groups = asc.all(f"/v1/apps/{app['id']}/subscriptionGroups")
    for group in groups:
        for sub in asc.all(f"/v1/subscriptionGroups/{group['id']}/subscriptions"):
            pid = sub["attributes"]["productId"].rsplit(".", 1)[-1]
            prices = asc.all(f"/v1/subscriptions/{sub['id']}/prices",
                             include="subscriptionPricePoint,territory", limit=200)
            print(f"ASC {pid} state={sub['attributes'].get('state')}"
                  f" priceTerritories={len(prices)} targetUSD={TARGET_USD.get(pid)}")
            if MODE != "apply" or pid not in TARGET_USD:
                continue
            points = asc.all(f"/v1/subscriptions/{sub['id']}/pricePoints",
                             **{"filter[territory]": "USA"})
            best = min(points, key=lambda p: abs(
                float(p["attributes"]["customerPrice"]) - TARGET_USD[pid]))
            print(f"  USA point {best['attributes']['customerPrice']}")
            eqs = asc.all(f"/v1/subscriptionPricePoints/{best['id']}/equalizations")
            targets = [(best, "USA")]
            for e in eqs:
                ter = (e.get("attributes") or {}).get("territory") or (
                    e.get("relationships", {}).get("territory", {})
                    .get("data", {}).get("id"))
                if ter:
                    targets.append((e, ter))
            ok = 0
            for point, ter in targets:
                body = {"data": {"type": "subscriptionPrices",
                                 "attributes": {"preserveCurrentPrice": False},
                                 "relationships": {
                                     "subscription": {"data": {
                                         "type": "subscriptions", "id": sub["id"]}},
                                     "subscriptionPricePoint": {"data": {
                                         "type": "subscriptionPricePoints",
                                         "id": point["id"]}},
                                     "territory": {"data": {
                                         "type": "territories", "id": ter}}}}}
                st, resp = asc.call("POST", "/v1/subscriptionPrices", body)
                if st >= 300:  # price change may need a future start date
                    body["data"]["attributes"]["startDate"] = (
                        date.today() + timedelta(days=1)).isoformat()
                    st, resp = asc.call("POST", "/v1/subscriptionPrices", body)
                if st < 300:
                    ok += 1
                elif ok == 0:
                    print("  first price error", st, str(resp)[:300])
            print(f"  prices set {ok}/{len(targets)}")
            tur_points = asc.all(f"/v1/subscriptions/{sub['id']}/pricePoints",
                                 **{"filter[territory]": "TUR"})
            if tur_points:
                tbest = min(tur_points, key=lambda p: abs(
                    float(p["attributes"]["customerPrice"]) - TARGET_TRY[pid]))
                body = {"data": {"type": "subscriptionPrices",
                                 "attributes": {"preserveCurrentPrice": False},
                                 "relationships": {
                                     "subscription": {"data": {
                                         "type": "subscriptions", "id": sub["id"]}},
                                     "subscriptionPricePoint": {"data": {
                                         "type": "subscriptionPricePoints",
                                         "id": tbest["id"]}},
                                     "territory": {"data": {
                                         "type": "territories", "id": "TUR"}}}}}
                st, resp = asc.call("POST", "/v1/subscriptionPrices", body)
                if st >= 300:
                    body["data"]["attributes"]["startDate"] = (
                        date.today() + timedelta(days=1)).isoformat()
                    st, resp = asc.call("POST", "/v1/subscriptionPrices", body)
                print(f"  TUR point {tbest['attributes']['customerPrice']} -> {st}")

    for iap in asc.all(f"/v1/apps/{app['id']}/inAppPurchasesV2"):
        pid = iap["attributes"]["productId"].rsplit(".", 1)[-1]
        st, sched = asc.call("GET", f"/v2/inAppPurchases/{iap['id']}/iapPriceSchedule",
                             include="baseTerritory,manualPrices")
        print(f"ASC {pid} state={iap['attributes'].get('state')} schedule->{st}"
              f" targetUSD={TARGET_USD.get(pid)}")
        if MODE == "apply" and pid in TARGET_USD:
            points = asc.all(f"/v2/inAppPurchases/{iap['id']}/pricePoints",
                             **{"filter[territory]": "USA"})
            best = min(points, key=lambda p: abs(
                float(p["attributes"]["customerPrice"]) - TARGET_USD[pid]))
            print(f"  USA point {best['attributes']['customerPrice']}")
            body = {"data": {"type": "inAppPurchasePriceSchedules",
                             "relationships": {
                                 "inAppPurchase": {"data": {
                                     "type": "inAppPurchases", "id": iap["id"]}},
                                 "baseTerritory": {"data": {
                                     "type": "territories", "id": "USA"}},
                                 "manualPrices": {"data": [{
                                     "type": "inAppPurchasePrices",
                                     "id": "${price1}"}]}}},
                    "included": [{"type": "inAppPurchasePrices", "id": "${price1}",
                                  "attributes": {"startDate": None},
                                  "relationships": {
                                      "inAppPurchasePricePoint": {"data": {
                                          "type": "inAppPurchasePricePoints",
                                          "id": best["id"]}}}}]}
            st, resp = asc.call("POST", "/v1/inAppPurchasePriceSchedules", body)
            print("  price schedule ->", st, "" if st < 300 else str(resp)[:400])


if __name__ == "__main__":
    print("MODE", MODE)
    play()
    apple()
    print("DONE", MODE)
