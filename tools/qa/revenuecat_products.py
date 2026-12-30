#!/usr/bin/env python3
"""Ensure RevenueCat products/entitlement/offerings for medicationreminder.

Project proj3c13b28f (verified 2026-12-30). Creates the six logical
products on play_store + app_store if missing, attaches all to
entitlement `pro`, ensures offerings default (current) + discount with
packages. Play subscription identifiers carry base plans; Apple IDs are
bundle-prefixed (fleet rule). The legacy bare Apple pro_lifetime stays
in RC but is detached once the prefixed one is attached. Idempotent.
Store records do not exist yet, so prices live on Play/Apple later;
this only prepares RC so prices can be matched at creation.
"""
import json, os, sys, time, urllib.error, urllib.request

PKG = "com.roidnet.medicationreminder"
PID = "proj3c13b28f"
RC = "https://api.revenuecat.com/v2"
KEY = os.environ.get("REVENUECAT_DEV_KEY", "").strip()
APPLY = len(sys.argv) > 1 and sys.argv[1] == "apply"
ERRORS = []
_last = [0.0]

PRODUCTS = [
    ("pro_weekly", "subscription", "Pro Weekly", "pro_weekly:weekly"),
    ("pro_monthly", "subscription", "Pro Monthly", "pro_monthly:monthly"),
    ("pro_yearly", "subscription", "Pro Yearly", "pro_yearly:yearly"),
    ("pro_lifetime", "lifetime", "Pro Lifetime", "pro_lifetime"),
    ("pro_yearly_discount", "subscription", "Pro Yearly Discount",
     "pro_yearly_discount:yearly-discount"),
    ("pro_lifetime_discount", "lifetime", "Pro Lifetime Discount",
     "pro_lifetime_discount"),
]
OFFERINGS = {
    "default": [("$rc_weekly", "pro_weekly"),
                ("$rc_monthly", "pro_monthly"),
                ("$rc_annual", "pro_yearly"),
                ("$rc_lifetime", "pro_lifetime")],
    "discount": [("yearly_discount", "pro_yearly_discount"),
                 ("lifetime_discount", "pro_lifetime_discount")],
}

def log(*a):
    print(*a, flush=True)

def rc(method, path, body=None):
    wait = 0.35 - (time.time() - _last[0])
    if wait > 0:
        time.sleep(wait)
    _last[0] = time.time()
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(RC + path, data=data, method=method, headers={
        "Authorization": f"Bearer {KEY}",
        "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=90) as resp:
            return resp.status, json.loads(resp.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        payload = e.read().decode(errors="replace")
        try:
            return e.code, json.loads(payload or "{}")
        except json.JSONDecodeError:
            return e.code, {"raw": payload[:600]}

def rc_items(path):
    out, url = [], path
    while url:
        st, data = rc("GET", url)
        if st >= 400:
            ERRORS.append(f"GET {url} -> {st}: {json.dumps(data)[:300]}")
            return out
        out += data.get("items", [])
        url = data.get("next_page")
    return out

def unwrap(items):
    out = []
    for it in items:
        inner = it.get("product") if isinstance(it, dict) else None
        out.append(inner if isinstance(inner, dict) and inner.get("id") else it)
    return out

def main():
    if not KEY:
        log("FATAL REVENUECAT_DEV_KEY missing")
        return 2
    projects = rc_items("/projects?limit=100")
    proj = next((p for p in projects if p.get("id") == PID), None)
    log("PROJECT", bool(proj), PID, (proj or {}).get("name"))
    if not proj:
        return 2
    apps = rc_items(f"/projects/{PID}/apps?limit=100")
    store_app = {}
    for a in apps:
        typ = a.get("type")
        ident = ((a.get("play_store") or {}).get("package_name")
                 or (a.get("app_store") or {}).get("bundle_id") or "")
        log("APP", typ, a["id"], ident)
        if typ in ("play_store", "app_store"):
            if ident != PKG:
                log("FATAL app identity mismatch", typ, ident)
                return 2
            store_app[typ] = a
    if set(store_app) != {"play_store", "app_store"}:
        log("FATAL missing store apps", sorted(store_app))
        return 2

    products = rc_items(f"/projects/{PID}/products?limit=100")
    def find(store, identifier):
        return next((p for p in products
                     if p.get("app_id") == store_app[store]["id"]
                     and p.get("store_identifier") == identifier), None)

    created = {}  # (store, logical) -> product
    for identifier, kind, display, play_identifier in PRODUCTS:
        for store in ("play_store", "app_store"):
            if kind == "subscription":
                typ = "subscription"
            else:
                typ = "one_time" if store == "play_store" else "non_consumable"
            sid = play_identifier if store == "play_store" else f"{PKG}.{identifier}"
            prod = find(store, sid)
            if prod:
                log("PRODUCT_EXISTS", store, sid, prod["id"], prod.get("type"))
                created[(store, identifier)] = prod
                continue
            if not APPLY:
                log("PLAN_CREATE_PRODUCT", store, sid, typ)
                continue
            st, data = rc("POST", f"/projects/{PID}/products", {
                "store_identifier": sid,
                "app_id": store_app[store]["id"],
                "type": typ, "display_name": display})
            log("PRODUCT_CREATE", store, sid, typ, st, (data or {}).get("id"))
            if st >= 400 or not (data or {}).get("id"):
                ERRORS.append(f"create product {store} {sid} {st}: "
                              f"{json.dumps(data)[:400]}")
            else:
                created[(store, identifier)] = data
                products.append(data)

    # Entitlement pro
    ents = rc_items(f"/projects/{PID}/entitlements?limit=100")
    ent = next((e for e in ents if e.get("lookup_key") == "pro"), None)
    if ent:
        log("ENTITLEMENT_EXISTS", ent["id"])
    elif APPLY:
        st, data = rc("POST", f"/projects/{PID}/entitlements",
                      {"lookup_key": "pro", "display_name": "Pro"})
        log("ENTITLEMENT_CREATE", st, (data or {}).get("id"))
        if st >= 400:
            ERRORS.append(f"create entitlement {st}")
        else:
            ent = data
    if APPLY and ent and created:
        attached = unwrap(rc_items(f"/projects/{PID}/entitlements/{ent['id']}/products?limit=100"))
        have = {p["id"] for p in attached}
        todo = [p for p in created.values() if p["id"] not in have]
        if todo:
            st, data = rc("POST", f"/projects/{PID}/entitlements/{ent['id']}"
                          "/actions/attach_products",
                          {"product_ids": [p["id"] for p in todo]})
            log("ENTITLEMENT_ATTACH", st, len(todo))
            if st >= 400:
                ERRORS.append(f"entitlement attach {st}: {json.dumps(data)[:300]}")
        else:
            log("ENTITLEMENT_ATTACH_OK")

    # Offerings + packages
    offerings = rc_items(f"/projects/{PID}/offerings?limit=100")
    off_by_key = {o["lookup_key"]: o for o in offerings}
    for off_key, pkgs in OFFERINGS.items():
        off = off_by_key.get(off_key)
        if off:
            log("OFFERING_EXISTS", off_key, off["id"], "is_current", off.get("is_current"))
        elif APPLY:
            st, data = rc("POST", f"/projects/{PID}/offerings", {
                "lookup_key": off_key, "display_name": off_key.title()})
            log("OFFERING_CREATE", off_key, st, (data or {}).get("id"))
            if st >= 400:
                ERRORS.append(f"create offering {off_key} {st}")
                continue
            off = data
            off_by_key[off_key] = off
        else:
            log("PLAN_CREATE_OFFERING", off_key)
            continue
        if APPLY and off_key == "default" and not off.get("is_current"):
            st, _ = rc("POST", f"/projects/{PID}/offerings/{off['id']}",
                       {"is_current": True})
            log("OFFERING_SET_CURRENT", off_key, st)
        existing = rc_items(f"/projects/{PID}/offerings/{off['id']}/packages?limit=100")
        pkg_by_key = {p["lookup_key"]: p for p in existing}
        for position, (pkg_key, identifier) in enumerate(pkgs, start=1):
            pkg = pkg_by_key.get(pkg_key)
            if pkg:
                log("PACKAGE_EXISTS", off_key, pkg_key, pkg["id"])
            elif APPLY:
                st, data = rc("POST", f"/projects/{PID}/offerings/{off['id']}/packages",
                              {"lookup_key": pkg_key,
                               "display_name": pkg_key.replace("$rc_", "")
                               .replace("_", " ").title(),
                               "position": position})
                log("PACKAGE_CREATE", off_key, pkg_key, st, (data or {}).get("id"))
                if st >= 400:
                    ERRORS.append(f"create package {off_key}/{pkg_key} {st}")
                    continue
                pkg = data
            else:
                log("PLAN_CREATE_PACKAGE", off_key, pkg_key)
                continue
            if not APPLY:
                continue
            attached = unwrap(rc_items(f"/projects/{PID}/packages/{pkg['id']}/products?limit=100"))
            have = {p["id"] for p in attached}
            todo = [created[(s, identifier)] for s in ("play_store", "app_store")
                    if (s, identifier) in created
                    and created[(s, identifier)]["id"] not in have]
            if todo:
                st, data = rc("POST", f"/projects/{PID}/packages/{pkg['id']}"
                              "/actions/attach_products",
                              {"products": [{"product_id": p["id"],
                                             "eligibility_criteria": "all"}
                                            for p in todo]})
                log("PACKAGE_ATTACH", off_key, pkg_key, st,
                    [p["store_identifier"] for p in todo])
                if st >= 400:
                    ERRORS.append(f"package attach {off_key}/{pkg_key} {st}: "
                                  f"{json.dumps(data)[:300]}")
            else:
                log("PACKAGE_ATTACH_OK", off_key, pkg_key)

    # Detach legacy bare Apple pro_lifetime (prefixed replaces it).
    if APPLY and ent:
        bare = find("app_store", "pro_lifetime")
        prefixed = created.get(("app_store", "pro_lifetime"))
        if bare and prefixed and bare["id"] != prefixed["id"]:
            st, _ = rc("POST", f"/projects/{PID}/entitlements/{ent['id']}"
                       "/actions/detach_products",
                       {"product_ids": [bare["id"]]})
            log("LEGACY_BARE_DETACH_ENTITLEMENT", st)
            for off in off_by_key.values():
                for pkg in rc_items(f"/projects/{PID}/offerings/{off['id']}/packages?limit=100"):
                    attached = unwrap(rc_items(f"/projects/{PID}/packages/{pkg['id']}/products?limit=100"))
                    if any(p["id"] == bare["id"] for p in attached):
                        st, _ = rc("POST", f"/projects/{PID}/packages/{pkg['id']}"
                                   "/actions/detach_products",
                                   {"product_ids": [bare["id"]]})
                        log("LEGACY_BARE_DETACH_PACKAGE", pkg["lookup_key"], st)

    # Delete the unprefixed Apple pro_lifetime leftover so read-back is exact.
    if APPLY:
        bare = find("app_store", "pro_lifetime")
        if bare:
            st, data = rc("DELETE", f"/projects/{PID}/products/{bare['id']}")
            log("STRAY_BARE_DELETE", bare["id"], st, json.dumps(data)[:300])
            if st >= 400:
                st2, data2 = rc("POST", f"/projects/{PID}/products/{bare['id']}/actions/archive")
                log("STRAY_BARE_ARCHIVE", st2, json.dumps(data2)[:300])
                if st2 >= 400:
                    ERRORS.append(f"stray bare delete/archive {st}/{st2}")

    # Read-back
    products = rc_items(f"/projects/{PID}/products?limit=100")
    store_of = {a["id"]: a.get("type") for a in apps}
    log("READBACK_PRODUCTS", json.dumps(sorted(
        [store_of.get(p.get("app_id")), p.get("store_identifier"),
         p.get("type"), p.get("state")] for p in products)))
    ents = rc_items(f"/projects/{PID}/entitlements?limit=100")
    for e in ents:
        attached = unwrap(rc_items(f"/projects/{PID}/entitlements/{e['id']}/products?limit=100"))
        log("READBACK_ENTITLEMENT", e.get("lookup_key"), sorted(
            [store_of.get(p.get("app_id")), p.get("store_identifier")]
            for p in attached))
    for o in rc_items(f"/projects/{PID}/offerings?limit=100"):
        for pk in rc_items(f"/projects/{PID}/offerings/{o['id']}/packages?limit=100"):
            attached = unwrap(rc_items(f"/projects/{PID}/packages/{pk['id']}/products?limit=100"))
            log("READBACK_PACKAGE", o.get("lookup_key"), pk.get("lookup_key"),
                sorted([store_of.get(p.get("app_id")), p.get("store_identifier")]
                       for p in attached))
    log("ERRORS", json.dumps(ERRORS))
    return 1 if ERRORS else 0

if __name__ == "__main__":
    sys.exit(main())
