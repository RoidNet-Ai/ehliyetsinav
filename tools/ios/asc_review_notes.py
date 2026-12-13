#!/usr/bin/env python3
"""App Review Information notes + description disclaimer (Guideline 2.1).

Modes: inspect | apply. inspect prints version/build/submission states,
current appStoreReviewDetail, USA prices and description disclaimer status.
apply PATCHes review-detail notes (preserving contact fields, setting the
contact phone), appends the non-affiliation disclaimer to every version
localization description that lacks it, then reads everything back.
"""
import os, sys, time, json
import jwt, requests
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
VERSION = sys.argv[2] if len(sys.argv) > 2 else '1.0.6'
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ['BUNDLE_ID']
PHONE = '+905510185488'
DISCLAIMER = {
    'en': 'Disclaimer: This is an independent study app. It is not affiliated with, endorsed by, or acting for the Turkish Ministry of National Education (MEB) or any government body, and it does not issue licences or official results. All questions are original practice material based on the public exam syllabus.',
    'tr': 'Sorumluluk reddi: Bu bağımsız bir çalışma uygulamasıdır. Milli Eğitim Bakanlığı (MEB) veya herhangi bir resmi kurumla bağlantılı değildir, onlar tarafından onaylanmamıştır ve ehliyet ya da resmi sonuç vermez. Tüm sorular, kamuya açık sınav müfredatına dayanan özgün alıştırma sorularıdır.',
    'ar': 'إخلاء مسؤولية: هذا تطبيق دراسة مستقل. لا يرتبط بوزارة التربية الوطنية التركية (MEB) أو أي جهة حكومية ولا يعمل باسمها، ولا يصدر رخص قيادة أو نتائج رسمية. جميع الأسئلة مواد تدريبية أصلية مبنية على منهج الامتحان المعلن.',
}
def token():
    now = int(time.time())
    return jwt.encode({'iss': os.environ['ASC_ISSUER_ID'], 'iat': now,
                       'exp': now + 900, 'aud': 'appstoreconnect-v1'},
                      os.environ['ASC_KEY_P8'], algorithm='ES256',
                      headers={'kid': os.environ['ASC_KEY_ID'], 'typ': 'JWT'})
def call(method, path, body=None, **params):
    h = {'Authorization': 'Bearer ' + token()}
    if body is not None:
        h['Content-Type'] = 'application/json'
    r = requests.request(method, API + path, headers=h, params=params, json=body)
    d = r.json() if r.content else {}
    print(method, path, '->', r.status_code)
    if r.status_code >= 300:
        print(json.dumps(d)[:4000])
    return r.status_code, d
def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            _, d = call('GET', url, **params); first = False
        else:
            d = requests.get(url, headers={'Authorization': 'Bearer ' + token()}).json()
        out += d.get('data', [])
        url = (d.get('links') or {}).get('next')
    return out

app = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})[0]['id']
print('APP', app)
ver = None
for v in getall(f'/v1/apps/{app}/appStoreVersions', **{'filter[platform]': 'IOS', 'limit': 20}):
    a = v['attributes']
    print('VERSION', a.get('versionString'), a.get('appStoreState'), v['id'])
    if a.get('versionString') == VERSION:
        ver = v
if not ver:
    print('BLOCKER version not found'); sys.exit(1)
_, bd = call('GET', f"/v1/appStoreVersions/{ver['id']}/build")
b = bd.get('data') or {}
print('BUILD', (b.get('attributes') or {}).get('version'),
      (b.get('attributes') or {}).get('processingState'))
for sub in getall(f'/v1/apps/{app}/reviewSubmissions', **{'limit': 20}):
    print('REVIEW_SUBMISSION', sub['id'], sub['attributes'])

# USA prices (best effort; subscription prices endpoint is per-subscription).
for s in getall(f'/v1/apps/{app}/subscriptionGroups', **{'limit': 10}):
    for sub in getall(f"/v1/subscriptionGroups/{s['id']}/subscriptions", **{'limit': 20}):
        pid = sub['attributes'].get('productId')
        _, pd = call('GET', f"/v1/subscriptions/{sub['id']}/prices",
                     **{'filter[territory]': 'USA', 'limit': 5,
                        'include': 'subscriptionPricePoint'})
        pts = {i['id']: i['attributes'].get('customerPrice')
               for i in pd.get('included', [])}
        prices = [pts.get((p.get('relationships', {}).get('subscriptionPricePoint', {})
                            .get('data') or {}).get('id'))
                  for p in pd.get('data', [])]
        print('PRICE_USA', pid, prices, sub['attributes'].get('state'))
for iap in getall(f'/v1/apps/{app}/inAppPurchasesV2', **{'limit': 20}):
    print('IAP', iap['attributes'].get('productId'), iap['attributes'].get('state'))

_, rd = call('GET', f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
detail = rd.get('data') or {}
print('REVIEW_DETAIL_ID', detail.get('id'))
print('REVIEW_DETAIL_ATTRS', json.dumps(detail.get('attributes') or {})[:2000])

locs = getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
              **{'limit': 50})
for loc in locs:
    a = loc['attributes']
    desc = a.get('description') or ''
    print('LOC', a.get('locale'), 'desc_len', len(desc),
          'disclaimer', ('MEB' in desc))

if MODE != 'apply':
    print('INSPECT_ONLY'); sys.exit(0)

notes = open('docs/store/app-review-notes.txt', encoding='utf-8').read().strip()
print('NOTES_LEN', len(notes))
attrs = dict(detail.get('attributes') or {})
attrs['notes'] = notes
attrs['contactPhone'] = PHONE
attrs.setdefault('demoAccountRequired', False)
if detail.get('id'):
    st, _ = call('PATCH', f"/v1/appStoreReviewDetails/{detail['id']}",
                 {'data': {'type': 'appStoreReviewDetails', 'id': detail['id'],
                           'attributes': attrs}})
else:
    st, created = call('POST', '/v1/appStoreReviewDetails',
                       {'data': {'type': 'appStoreReviewDetails',
                                 'attributes': attrs,
                                 'relationships': {'appStoreVersion': {
                                     'data': {'type': 'appStoreVersions',
                                              'id': ver['id']}}}}})
    detail = created.get('data') or {}
print('NOTES_PATCH_STATUS', st)
if st >= 300:
    sys.exit(1)

for loc in locs:
    a = loc['attributes']
    locale = a.get('locale') or ''
    desc = (a.get('description') or '').rstrip()
    if 'MEB' in desc:
        print('DISCLAIMER_PRESENT', locale); continue
    lang = 'ar' if locale.startswith('ar') else 'tr' if locale.startswith('tr') else 'en'
    new_desc = desc + '\n\n' + DISCLAIMER[lang]
    if len(new_desc) > 4000:
        print('DISCLAIMER_SKIP_TOO_LONG', locale, len(new_desc)); continue
    st, _ = call('PATCH', f"/v1/appStoreVersionLocalizations/{loc['id']}",
                 {'data': {'type': 'appStoreVersionLocalizations',
                           'id': loc['id'],
                           'attributes': {'description': new_desc}}})
    print('DISCLAIMER_PATCH', locale, st)

# Independent read-back.
_, rd2 = call('GET', f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
a2 = (rd2.get('data') or {}).get('attributes') or {}
print('READBACK_NOTES_LEN', len(a2.get('notes') or ''))
print('READBACK_NOTES_HEAD', (a2.get('notes') or '')[:200].replace('\n', ' | '))
print('READBACK_PHONE', a2.get('contactPhone'),
      'demoRequired', a2.get('demoAccountRequired'))
for loc in getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
                  **{'limit': 50}):
    a = loc['attributes']
    print('READBACK_LOC', a.get('locale'), 'disclaimer',
          ('MEB' in (a.get('description') or '')))
print('APPLY_DONE')
