import json,sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1]
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
def show(tag,r):
    print(tag,r.status_code,json.dumps(r.json())[:1500] if r.content else '')
    return r
e=show('EDIT_CREATE',s.post(B+'/edits',json={}))
eid=e.json()['id']
t=s.get(B+f'/edits/{eid}/tracks');print('TRACKS',t.status_code)
for tr in t.json().get('tracks',[]):
    print('TRACK',tr['track'],[(r.get('status'),r.get('versionCodes'),r.get('name'),r.get('userFraction')) for r in tr.get('releases',[])])
d=s.get(B+f'/edits/{eid}/details');print('DETAILS',d.status_code,json.dumps(d.json())[:800])
l=s.get(B+f'/edits/{eid}/listings');print('LISTINGS',l.status_code)
for x in l.json().get('listings',[]):
    print('LISTING',x.get('language'),'title=',bool(x.get('title')),'short=',bool(x.get('shortDescription')),'full_len=',len(x.get('fullDescription') or ''))
    for typ in ('icon','featureGraphic','phoneScreenshots','sevenInchScreenshots','tenInchScreenshots'):
        im=s.get(B+f"/edits/{eid}/listings/{x['language']}/{typ}")
        print(' IMAGE',x['language'],typ,im.status_code,len(im.json().get('images',[])) if im.status_code==200 else im.text[:200])
# Explicitly send changes for review (supply commit alone left them unsent).
r=show('COMMIT_SEND_FOR_REVIEW',s.post(B+f'/edits/{eid}:commit',params={'changesNotSentForReview':'false'}))
e2=s.post(B+'/edits',json={});print('EDIT2',e2.status_code)
if e2.status_code==200:
    eid2=e2.json()['id']
    t=s.get(B+f'/edits/{eid2}/tracks')
    for tr in t.json().get('tracks',[]):
        print('TRACK_AFTER',tr['track'],[(x.get('status'),x.get('versionCodes'),x.get('name')) for x in tr.get('releases',[])])
    s.delete(B+f'/edits/{eid2}')
sys.exit(0 if r.status_code==200 else 1)
