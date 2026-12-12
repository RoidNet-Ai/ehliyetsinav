"""Read-only store asset matrix: Play images per locale + ASC screenshots.

One careful enumeration, no retries: on ASC 429 it prints the rate-limit
and stops Apple calls. Play: opens an edit, reads, deletes it.
"""
import os, sys
sys.path.insert(0, 'tools/ios')
from asc_publish import Client, app_id  # noqa: E402

PKG = 'com.roidnet.ehliyetsinav'
PLAY_TYPES = ['icon', 'featureGraphic', 'phoneScreenshots',
              'sevenInchScreenshots', 'tenInchScreenshots', 'tvBanner',
              'wearScreenshots']


def play():
    from google.auth.transport.requests import AuthorizedSession
    from google.oauth2 import service_account
    c = service_account.Credentials.from_service_account_file(
        'play-sa.json',
        scopes=['https://www.googleapis.com/auth/androidpublisher'])
    s = AuthorizedSession(c)
    B = ('https://androidpublisher.googleapis.com/androidpublisher/v3'
         f'/applications/{PKG}')
    e = s.post(B + '/edits', json={}); e.raise_for_status()
    eid = e.json()['id']
    try:
        r = s.get(f'{B}/edits/{eid}/listings'); r.raise_for_status()
        locales = [x['language'] for x in r.json().get('listings', [])]
        print('PLAY locales', locales)
        for loc in locales:
            counts = {}
            for t in PLAY_TYPES:
                rr = s.get(f'{B}/edits/{eid}/listings/{loc}/{t}')
                counts[t] = (len(rr.json().get('images', []))
                             if rr.ok else f'HTTP{rr.status_code}')
            print('PLAY', loc, counts)
    finally:
        s.delete(f'{B}/edits/{eid}')


def apple():
    client = Client(os.environ['ASC_KEY_P8'].strip(),
                    os.environ['ASC_KEY_ID'].strip(),
                    os.environ['ASC_ISSUER_ID'].strip())
    try:
        app = app_id(client, os.environ.get('BUNDLE_ID', PKG))
        versions = client.all(f'/v1/apps/{app}/appStoreVersions',
                              **{'filter[platform]': 'IOS', 'limit': 10})
        for v in versions:
            a = v['attributes']
            print('ASC version', a.get('versionString'), a.get('appStoreState'),
                  'releaseType', a.get('releaseType'))
        ver = next((v for v in versions
                    if v['attributes'].get('versionString') == '1.0.6'),
                   versions[0] if versions else None)
        if not ver:
            print('ASC no version'); return
        locs = client.all(
            f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
            **{'limit': 50})
        for loc in locs:
            locale = loc['attributes'].get('locale')
            sets = client.all(
                f"/v1/appStoreVersionLocalizations/{loc['id']}"
                '/appScreenshotSets', **{'limit': 50})
            if not sets:
                print('ASC', locale, 'NO SCREENSHOT SETS')
            for st in sets:
                shots = client.all(
                    f"/v1/appScreenshotSets/{st['id']}/appScreenshots",
                    **{'limit': 50})
                states = {}
                for sh in shots:
                    ds = (sh['attributes'].get('assetDeliveryState') or {})
                    states[ds.get('state')] = states.get(ds.get('state'), 0) + 1
                print('ASC', locale,
                      st['attributes'].get('screenshotDisplayType'),
                      'count', len(shots), 'states', states)
        # Review submission + attached build state (INVALID_BINARY diag).
        try:
            subs = client.all(f'/v1/apps/{app}/reviewSubmissions',
                              **{'filter[platform]': 'IOS', 'limit': 10})
            for sub in subs:
                print('ASC reviewSubmission', sub['id'],
                      sub['attributes'].get('state'),
                      'submittedDate', sub['attributes'].get('submittedDate'))
                items = client.all(
                    f"/v1/reviewSubmissions/{sub['id']}/items",
                    **{'limit': 50})
                for it in items:
                    print('ASC  item', it['attributes'].get('state'),
                          it.get('relationships', {}).keys())
            b = client.call('GET',
                            f"/v1/appStoreVersions/{ver['id']}/build")
            bd = b.get('data') or {}
            print('ASC attached build', bd.get('id'),
                  (bd.get('attributes') or {}).get('version'),
                  (bd.get('attributes') or {}).get('processingState'),
                  'usesNonExemptEncryption',
                  (bd.get('attributes') or {}).get('usesNonExemptEncryption'))
        except Exception as ex:
            print('ASC review/build state unavailable:', str(ex)[:400])
        # Header / custom product page asset exposure.
        try:
            cpp = client.all(f'/v1/apps/{app}/appCustomProductPages',
                             **{'limit': 10})
            print('ASC customProductPages', len(cpp),
                  [c['attributes'].get('name') for c in cpp])
        except Exception as ex:
            print('ASC customProductPages unavailable:', str(ex)[:300])
    except Exception as ex:
        msg = str(ex)
        print('ASC ERROR', msg[:500])
        if '429' in msg:
            print('ASC RATE LIMITED (429): stopping, no retries')


if __name__ == '__main__':
    play()
    apple()
