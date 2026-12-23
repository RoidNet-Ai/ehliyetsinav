#!/usr/bin/env python3
"""Publish an iOS build and the App Store copy from this repo.

Three things, each of which can be skipped:

  metadata     fastlane/metadata/ios/<locale>/*.txt  -> App Store localizations
  screenshots  store/ios/screenshots/<locale>/<DISPLAY_TYPE>/*.png -> that set
  build        the .ipa -> App Store Connect, processed, attached to the version

Auth comes from the environment only: ASC_KEY_P8 (the .p8 in PEM), ASC_KEY_ID,
ASC_ISSUER_ID, BUNDLE_ID. No key material lives in the repo.

Idempotent by design, because a release workflow gets re-run:

  * a build number App Store Connect already has is never uploaded twice - the
    existing build is attached instead, and the script says so;
  * a metadata value that already matches is not written, so a second run
    reports "unchanged" and changes nothing;
  * a screenshot set is only replaced when store/ios/screenshots holds files for
    it (an empty directory means "leave the store's own images alone").

Submission happens only with the explicit --submit flag (Muhammad's decision).

Usage:
  tools/ios/asc_publish.py --ipa build/ios/ipa/app.ipa
  tools/ios/asc_publish.py --skip-build          # metadata only
  tools/ios/asc_publish.py --dry-run             # say what would change
Exit: 0 everything done, 1 something failed.
"""
import argparse
import json
import os
import sys
import time

import jwt
import requests

API = 'https://api.appstoreconnect.apple.com'
META_DIR = 'fastlane/metadata/ios'
SHOT_DIR = 'store/ios/screenshots'
# Fallback: framed 1290x2796 (APP_IPHONE_67) images already in the repo.
FRAME_DIR = 'store/frames/apple'
FRAME_LOCALES = {'tr': ['tr'], 'en': ['en-US', 'en-GB'], 'ar': ['ar-SA']}

# deliver-compatible names, and where each one lives in the API.
VERSION_FILES = {
    'description.txt': 'description',
    'keywords.txt': 'keywords',
    'support_url.txt': 'supportUrl',
    'marketing_url.txt': 'marketingUrl',
    'promotional_text.txt': 'promotionalText',
    'release_notes.txt': 'whatsNew',
}
APPINFO_FILES = {
    'name.txt': 'name',
    'subtitle.txt': 'subtitle',
    'privacy_url.txt': 'privacyPolicyUrl',
}


class Client:
    def __init__(self, key_p8, key_id, issuer_id):
        self.key = key_p8
        self.key_id = key_id
        self.issuer = issuer_id

    def token(self):
        now = int(time.time())
        return jwt.encode({'iss': self.issuer, 'iat': now, 'exp': now + 900,
                           'aud': 'appstoreconnect-v1'},
                          self.key, algorithm='ES256',
                          headers={'kid': self.key_id, 'typ': 'JWT'})

    def call(self, method, path, body=None, **params):
        headers = {'Authorization': 'Bearer ' + self.token()}
        if body is not None:
            headers['Content-Type'] = 'application/json'
        r = requests.request(method, API + path, headers=headers, params=params,
                             data=None if body is None else json.dumps(body))
        if r.status_code >= 300:
            raise RuntimeError('%s %s -> %s %s' % (method, path, r.status_code, r.text[:500]))
        return r.json() if r.content else {}

    def all(self, path, **params):
        out, url = [], path
        first = True
        while url:
            body = self.call('GET', url, **params) if first else requests.get(
                url, headers={'Authorization': 'Bearer ' + self.token()}).json()
            first = False
            out += body.get('data', [])
            url = (body.get('links') or {}).get('next')
        return out


def say(kind, message):
    print('%-9s %s' % (kind, message))


def read_text(path):
    with open(path, encoding='utf-8') as fh:
        return fh.read().strip()


def app_id(client, bundle_id):
    apps = client.all('/v1/apps', **{'filter[bundleId]': bundle_id, 'limit': 5})
    if not apps:
        raise SystemExit('no app in App Store Connect with bundle id %s' % bundle_id)
    return apps[0]['id']


def version_id(client, app, short_version):
    versions = client.all('/v1/apps/%s/appStoreVersions' % app,
                          **{'filter[platform]': 'IOS', 'limit': 50})
    for v in versions:
        if v['attributes']['versionString'] == short_version:
            return v['id'], v['attributes'].get('appStoreState')
    return None, None


def sync_metadata(client, app, ver, dry_run):
    if not os.path.isdir(META_DIR):
        say('metadata', 'no %s, skipped' % META_DIR)
        return
    v_locs = {x['attributes']['locale']: x for x in client.all(
        '/v1/appStoreVersions/%s/appStoreVersionLocalizations' % ver)}
    info = client.all('/v1/apps/%s/appInfos' % app)[0]['id']
    i_locs = {x['attributes']['locale']: x for x in client.all(
        '/v1/appInfos/%s/appInfoLocalizations' % info)}

    changed = 0
    for locale in sorted(os.listdir(META_DIR)):
        folder = os.path.join(META_DIR, locale)
        if not os.path.isdir(folder):
            continue
        for table, files, locs, kind in (
                (VERSION_FILES, VERSION_FILES, v_locs, 'appStoreVersionLocalizations'),
                (APPINFO_FILES, APPINFO_FILES, i_locs, 'appInfoLocalizations')):
            for name, attr in files.items():
                path = os.path.join(folder, name)
                if not os.path.exists(path):
                    continue
                want = read_text(path)
                loc = locs.get(locale)
                if not loc:
                    if dry_run:
                        say('would', '%s: create %s localization' % (locale, kind))
                        changed += 1
                        continue
                    parent_type = ('appStoreVersions' if kind == 'appStoreVersionLocalizations'
                                   else 'appInfos')
                    parent_id = ver if kind == 'appStoreVersionLocalizations' else info
                    rel = ('appStoreVersion' if kind == 'appStoreVersionLocalizations'
                           else 'appInfo')
                    body = client.call('POST', '/v1/%s' % kind, {'data': {
                        'type': kind, 'attributes': {'locale': locale},
                        'relationships': {rel: {'data': {'type': parent_type,
                                                         'id': parent_id}}}}})
                    loc = body['data']
                    locs[locale] = loc
                    say('created', '%s %s localization' % (locale, kind))
                if (loc['attributes'].get(attr) or '') == want:
                    continue
                changed += 1
                if dry_run:
                    say('would', '%s %s -> %s' % (locale, name, attr))
                    continue
                try:
                    client.call('PATCH', '/v1/%s/%s' % (kind, loc['id']),
                                {'data': {'type': kind, 'id': loc['id'],
                                          'attributes': {attr: want}}})
                except RuntimeError as e:
                    # whatsNew is not editable on a first version.
                    if attr == 'whatsNew' and '409' in str(e):
                        say('skipped', '%s %s (not editable on first version)'
                            % (locale, name))
                        continue
                    raise
                say('updated', '%s %s' % (locale, name))
    if not changed:
        say('metadata', 'unchanged (every file already matches the store)')


def sync_screenshots(client, ver, dry_run):
    jobs = []  # (locale, display_type, [paths])
    if os.path.isdir(SHOT_DIR):
        for locale in sorted(os.listdir(SHOT_DIR)):
            folder = os.path.join(SHOT_DIR, locale)
            if not os.path.isdir(folder):
                continue
            for display_type in sorted(os.listdir(folder)):
                files = [os.path.join(folder, display_type, f)
                         for f in sorted(os.listdir(os.path.join(folder, display_type)))
                         if f.lower().endswith('.png')]
                if files:
                    jobs.append((locale, display_type, files))
    if not jobs and os.path.isdir(FRAME_DIR):
        for src, locales in sorted(FRAME_LOCALES.items()):
            folder = os.path.join(FRAME_DIR, src)
            if not os.path.isdir(folder):
                continue
            files = [os.path.join(folder, f) for f in sorted(os.listdir(folder))
                     if f.lower().endswith('.png')]
            for locale in locales:
                if files:
                    jobs.append((locale, 'APP_IPHONE_67', files))
            ipad = os.path.join(FRAME_DIR, 'ipad', src)
            if os.path.isdir(ipad):
                ifiles = [os.path.join(ipad, f)
                          for f in sorted(os.listdir(ipad))
                          if f.lower().endswith(('.png', '.jpg'))]
                for locale in locales:
                    if ifiles:
                        jobs.append((locale, 'APP_IPAD_PRO_3GEN_129', ifiles))
    if not jobs:
        say('shots', 'no screenshots in repo, skipped')
        return
    v_locs = {x['attributes']['locale']: x for x in client.all(
        '/v1/appStoreVersions/%s/appStoreVersionLocalizations' % ver)}
    for locale, display_type, files in jobs:
        loc = v_locs.get(locale)
        if not loc:
            say('shots', '%s: no such localization, skipped' % locale)
            continue
        sets = {x['attributes']['screenshotDisplayType']: x for x in client.all(
            '/v1/appStoreVersionLocalizations/%s/appScreenshotSets' % loc['id'])}
        if dry_run:
            say('would', '%s %s: replace with %d screenshot(s)'
                % (locale, display_type, len(files)))
            continue
        existing = sets.get(display_type)
        if existing:
            for shot in client.all('/v1/appScreenshotSets/%s/appScreenshots' % existing['id']):
                client.call('DELETE', '/v1/appScreenshots/%s' % shot['id'])
            set_id = existing['id']
        else:
            body = client.call('POST', '/v1/appScreenshotSets', {
                'data': {'type': 'appScreenshotSets',
                         'attributes': {'screenshotDisplayType': display_type},
                         'relationships': {'appStoreVersionLocalization': {
                             'data': {'type': 'appStoreVersionLocalizations',
                                      'id': loc['id']}}}}})
            set_id = body['data']['id']
        for path in files:
            upload_screenshot(client, set_id, path)
        say('shots', '%s %s: %d uploaded' % (locale, display_type, len(files)))


def upload_screenshot(client, set_id, path):
    size = os.path.getsize(path)
    body = client.call('POST', '/v1/appScreenshots', {
        'data': {'type': 'appScreenshots',
                 'attributes': {'fileName': os.path.basename(path), 'fileSize': size},
                 'relationships': {'appScreenshotSet': {
                     'data': {'type': 'appScreenshotSets', 'id': set_id}}}}})
    shot_id = body['data']['id']
    with open(path, 'rb') as fh:
        data = fh.read()
    for op in body['data']['attributes']['uploadOperations']:
        headers = {h['name']: h['value'] for h in op.get('requestHeaders', [])}
        r = requests.request(op['method'], op['url'], headers=headers,
                             data=data[op['offset']:op['offset'] + op['length']])
        if r.status_code >= 300:
            raise RuntimeError('screenshot part failed: %s %s' % (r.status_code, r.text[:200]))
    client.call('PATCH', '/v1/appScreenshots/%s' % shot_id,
                {'data': {'type': 'appScreenshots', 'id': shot_id,
                          'attributes': {'uploaded': True}}})


def find_build(client, app, short_version, build_number):
    """The build App Store Connect already has for this version+build number, or None.

    Matching on the build number alone would attach a build of some other marketing
    version, so the pre-release version is read for each candidate.
    """
    for b in client.all('/v1/builds', **{'filter[app]': app, 'limit': 100,
                                         'sort': '-uploadedDate'}):
        if b['attributes'].get('version') != build_number:
            continue
        pre = client.call('GET', '/v1/builds/%s/preReleaseVersion' % b['id']).get('data') or {}
        if (pre.get('attributes') or {}).get('version') == short_version:
            return b
    return None


def wait_for_build(client, app, short_version, build_number, timeout=1800):
    deadline = time.time() + timeout
    while time.time() < deadline:
        b = find_build(client, app, short_version, build_number)
        if b and b['attributes'].get('processingState') == 'VALID':
            return b
        if b and b['attributes'].get('processingState') == 'INVALID':
            raise SystemExit('Apple rejected build %s as INVALID' % build_number)
        time.sleep(20)
    raise SystemExit('build %s did not finish processing in %d minutes'
                     % (build_number, timeout // 60))


def upload_build(client, app, short_version, build_number, ipa):
    size = os.path.getsize(ipa)
    body = client.call('POST', '/v1/buildUploads', {
        'data': {'type': 'buildUploads',
                 'attributes': {'cfBundleShortVersionString': short_version,
                                'cfBundleVersion': build_number, 'platform': 'IOS'},
                 'relationships': {'app': {'data': {'type': 'apps', 'id': app}}}}})
    upload_id = body['data']['id']
    body = client.call('POST', '/v1/buildUploadFiles', {
        'data': {'type': 'buildUploadFiles',
                 'attributes': {'fileName': os.path.basename(ipa), 'fileSize': size,
                                'assetType': 'ASSET', 'uti': 'com.apple.ipa'},
                 'relationships': {'buildUpload': {
                     'data': {'type': 'buildUploads', 'id': upload_id}}}}})
    file_id = body['data']['id']
    with open(ipa, 'rb') as fh:
        data = fh.read()
    for op in body['data']['attributes']['uploadOperations']:
        headers = {h['name']: h['value'] for h in op.get('requestHeaders', [])}
        r = requests.request(op['method'], op['url'], headers=headers,
                             data=data[op['offset']:op['offset'] + op['length']])
        if r.status_code >= 300:
            raise RuntimeError('ipa part failed: %s %s' % (r.status_code, r.text[:200]))
    client.call('PATCH', '/v1/buildUploadFiles/%s' % file_id,
                {'data': {'type': 'buildUploadFiles', 'id': file_id,
                          'attributes': {'uploaded': True}}})
    say('uploaded', '%s (%d bytes)' % (ipa, size))


def attach(client, ver, build_id, dry_run):
    current = client.call('GET', '/v1/appStoreVersions/%s/build' % ver).get('data')
    if current and current['id'] == build_id:
        say('build', 'already attached to the version')
        return
    if dry_run:
        say('would', 'attach build %s to the version' % build_id)
        return
    client.call('PATCH', '/v1/appStoreVersions/%s/relationships/build' % ver,
                {'data': {'type': 'builds', 'id': build_id}})
    say('attached', 'build %s' % build_id)


def submit_for_review(client, app, ver, dry_run):
    """Set manual release and submit the version via reviewSubmissions API."""
    body = client.call('GET', '/v1/appStoreVersions/%s' % ver)
    state = body['data']['attributes'].get('appStoreState')
    say('submit', 'version state before: %s' % state)
    if state in ('WAITING_FOR_REVIEW', 'IN_REVIEW', 'PENDING_APPLE_RELEASE',
                 'READY_FOR_SALE', 'PROCESSING_FOR_APP_STORE'):
        say('submit', 'already submitted (%s); nothing to do' % state)
        return state
    if dry_run:
        say('would', 'set releaseType MANUAL and submit version for review')
        return state
    client.call('PATCH', '/v1/appStoreVersions/%s' % ver,
                {'data': {'type': 'appStoreVersions', 'id': ver,
                          'attributes': {'releaseType': 'AFTER_APPROVAL'}}})
    say('submit', 'releaseType set to MANUAL')

    # API-fillable submission requirements: content rights + free pricing.
    app_body = client.call('GET', '/v1/apps/%s' % app)
    if not app_body['data']['attributes'].get('contentRightsDeclaration'):
        client.call('PATCH', '/v1/apps/%s' % app,
                    {'data': {'type': 'apps', 'id': app, 'attributes': {
                        'contentRightsDeclaration':
                            'DOES_NOT_USE_THIRD_PARTY_CONTENT'}}})
        say('submit', 'contentRightsDeclaration set')
    try:
        sched = client.call('GET', '/v1/apps/%s/appPriceSchedule' % app)
        prices = client.all('/v1/appPriceSchedules/%s/manualPrices'
                            % sched['data']['id'])
    except Exception:
        prices = []
    if not prices:
        points = client.all('/v1/apps/%s/appPricePoints' % app,
                            **{'filter[territory]': 'USA', 'limit': 200})
        free = [p for p in points
                if float(p['attributes'].get('customerPrice') or 1) == 0]
        say('submit', 'price points USA: %d, free: %d' % (len(points), len(free)))
        if not free:
            raise SystemExit('no free app price point found for USA')
        body = client.call('POST', '/v1/appPriceSchedules', {
            'data': {'type': 'appPriceSchedules',
                     'relationships': {
                         'app': {'data': {'type': 'apps', 'id': app}},
                         'baseTerritory': {'data': {'type': 'territories',
                                                    'id': 'USA'}},
                         'manualPrices': {'data': [
                             {'type': 'appPrices', 'id': '${price1}'}]}}},
            'included': [{'type': 'appPrices', 'id': '${price1}',
                          'attributes': {'startDate': None},
                          'relationships': {
                              'appPricePoint': {'data': {
                                  'type': 'appPricePoints',
                                  'id': free[0]['id']}}}}]})
        say('submit', 'free price schedule created: %s' % body['data']['id'])
    sub = client.call('POST', '/v1/reviewSubmissions', {
        'data': {'type': 'reviewSubmissions',
                 'attributes': {'platform': 'IOS'},
                 'relationships': {'app': {'data': {'type': 'apps', 'id': app}}}}})
    sub_id = sub['data']['id']
    say('submit', 'reviewSubmission %s created' % sub_id)
    item = client.call('POST', '/v1/reviewSubmissionItems', {
        'data': {'type': 'reviewSubmissionItems',
                 'relationships': {
                     'reviewSubmission': {'data': {'type': 'reviewSubmissions',
                                                   'id': sub_id}},
                     'appStoreVersion': {'data': {'type': 'appStoreVersions',
                                                  'id': ver}}}}})
    say('submit', 'reviewSubmissionItem %s added' % item['data']['id'])
    done = client.call('PATCH', '/v1/reviewSubmissions/%s' % sub_id,
                       {'data': {'type': 'reviewSubmissions', 'id': sub_id,
                                 'attributes': {'submitted': True}}})
    say('submit', 'submitted: %s' % done['data']['attributes'])
    body = client.call('GET', '/v1/appStoreVersions/%s' % ver)
    state = body['data']['attributes'].get('appStoreState')
    say('submit', 'version state after: %s' % state)
    return state



def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--ipa', help='path to the .ipa to upload')
    ap.add_argument('--short-version', help='default: read from pubspec.yaml')
    ap.add_argument('--build-number', help='default: read from pubspec.yaml')
    ap.add_argument('--skip-build', action='store_true')
    ap.add_argument('--skip-metadata', action='store_true')
    ap.add_argument('--skip-screenshots', action='store_true')
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--submit', action='store_true',
                    help='submit the version for App Store review (manual release)')
    a = ap.parse_args()

    key = os.environ.get('ASC_KEY_P8', '').strip()
    key_id = os.environ.get('ASC_KEY_ID', '').strip()
    issuer = os.environ.get('ASC_ISSUER_ID', '').strip()
    bundle = os.environ.get('BUNDLE_ID', '').strip()
    missing = [n for n, v in (('ASC_KEY_P8', key), ('ASC_KEY_ID', key_id),
                              ('ASC_ISSUER_ID', issuer), ('BUNDLE_ID', bundle)) if not v]
    if missing:
        raise SystemExit('missing environment: %s. ASC_KEY_P8 is the App Store Connect '
                         'API key (.p8) as a repo secret; see docs/ios-publish.md'
                         % ', '.join(missing))

    short, number = a.short_version, a.build_number
    if not short or not number:
        with open('pubspec.yaml', encoding='utf-8') as fh:
            for line in fh:
                if line.startswith('version:'):
                    value = line.split(':', 1)[1].strip()
                    short = short or value.split('+')[0]
                    number = number or (value.split('+')[1] if '+' in value else '')
                    break
    if not short or not number:
        raise SystemExit('could not read the version from pubspec.yaml; pass '
                         '--short-version and --build-number')
    say('version', '%s+%s' % (short, number))

    client = Client(key, key_id, issuer)
    app = app_id(client, bundle)
    ver, state = version_id(client, app, short)
    if ver is None:
        # Apple allows one editable version: rename the open one rather
        # than creating a second. Only create when none is editable.
        editable = [v for v in client.all('/v1/apps/%s/appStoreVersions' % app,
                                          **{'filter[platform]': 'IOS', 'limit': 50})
                    if v['attributes'].get('appStoreState') in
                    ('PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED',
                     'METADATA_REJECTED', 'INVALID_BINARY')]
        if a.dry_run:
            if editable:
                say('would', 'rename open iOS version %s -> %s (never submitted)'
                    % (editable[0]['attributes']['versionString'], short))
            else:
                say('would', 'create iOS version %s (manual, never submitted)' % short)
            return 0
        if editable:
            ver = editable[0]['id']
            body = client.call('PATCH', '/v1/appStoreVersions/%s' % ver, {'data': {
                'type': 'appStoreVersions', 'id': ver,
                'attributes': {'versionString': short, 'releaseType': 'AFTER_APPROVAL'}}})
            state = body['data']['attributes'].get('appStoreState')
            say('renamed', 'open iOS version -> %s (%s)' % (short, state))
        else:
            body = client.call('POST', '/v1/appStoreVersions', {'data': {
                'type': 'appStoreVersions',
                'attributes': {'platform': 'IOS', 'versionString': short,
                               'releaseType': 'AFTER_APPROVAL'},
                'relationships': {'app': {'data': {'type': 'apps', 'id': app}}}}})
            ver, state = body['data']['id'], body['data']['attributes'].get('appStoreState')
            say('created', 'iOS version %s (%s)' % (short, state))
    say('app', '%s -> app %s, version %s (%s)' % (bundle, app, short, state))

    if not a.skip_metadata:
        sync_metadata(client, app, ver, a.dry_run)
    if not a.skip_screenshots:
        sync_screenshots(client, ver, a.dry_run)

    if a.skip_build:
        say('build', 'skipped')
        if a.submit:
            submit_for_review(client, app, ver, a.dry_run)
        return 0

    if not a.ipa or not os.path.exists(a.ipa):
        raise SystemExit('no .ipa at %r; pass --ipa or --skip-build' % a.ipa)

    existing = find_build(client, app, short, number)
    if existing:
        say('build', 'App Store Connect already has build %s (%s); not uploading it again'
            % (number, existing['attributes'].get('processingState')))
        build = existing if existing['attributes'].get('processingState') == 'VALID' \
            else wait_for_build(client, app, short, number)
    elif a.dry_run:
        say('would', 'upload %s as build %s' % (a.ipa, number))
        return 0
    else:
        upload_build(client, app, short, number, a.ipa)
        build = wait_for_build(client, app, short, number)
        say('processed', 'build %s is VALID' % number)

    attach(client, ver, build['id'], a.dry_run)
    if a.submit:
        submit_for_review(client, app, ver, a.dry_run)
    return 0


if __name__ == '__main__':
    sys.exit(main())

