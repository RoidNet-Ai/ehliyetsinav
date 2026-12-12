import json,sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1]
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
NOTES={
 'tr-TR':"\U0001F389 Ehliyet S\u0131nav\u0131 1.0.6 yay\u0131nda!\n\u2705 Sorular\u0131n %60'\u0131 \u00fccretsiz: 839 sorudan 503'\u00fc a\u00e7\u0131k\n\u2705 Yenilenen ders ve konu ekranlar\u0131, net \u00fccretsiz ba\u015flang\u0131\u00e7\n\u2705 T\u00fcrk\u00e7e, Arap\u00e7a ve \u0130ngilizce aray\u00fcz\n\u2B50 Uygulamay\u0131 be\u011fendiyseniz 5 y\u0131ld\u0131z vermeyi unutmay\u0131n!",
 'en-US':"\U0001F389 Driving Test 1.0.6 is here!\n\u2705 60% of questions free: 503 of 839 open\n\u2705 Redesigned section and topic screens with a clear free start\n\u2705 Turkish, Arabic and English interface\n\u2B50 Enjoying the app? Please rate us 5 stars!",
 'ar':"\U0001F389 \u0627\u062e\u062a\u0628\u0627\u0631 \u0627\u0644\u0642\u064a\u0627\u062f\u0629 1.0.6 \u0648\u0635\u0644!\n\u2705 60\u066a \u0645\u0646 \u0627\u0644\u0623\u0633\u0626\u0644\u0629 \u0645\u062c\u0627\u0646\u064b\u0627: 503 \u0645\u0646 839 \u0645\u0641\u062a\u0648\u062d\u0629\n\u2705 \u0634\u0627\u0634\u0627\u062a \u0623\u0642\u0633\u0627\u0645 \u0648\u0645\u0648\u0627\u0636\u064a\u0639 \u0645\u0635\u0645\u0645\u0629 \u0645\u0646 \u062c\u062f\u064a\u062f \u0645\u0639 \u0628\u062f\u0627\u064a\u0629 \u0645\u062c\u0627\u0646\u064a\u0629 \u0648\u0627\u0636\u062d\u0629\n\u2705 \u0648\u0627\u062c\u0647\u0629 \u0628\u0627\u0644\u062a\u0631\u0643\u064a\u0629 \u0648\u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0648\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629\n\u2B50 \u0623\u0639\u062c\u0628\u0643 \u0627\u0644\u062a\u0637\u0628\u064a\u0642\u061f \u0642\u064a\u0651\u0645\u0646\u0627 5 \u0646\u062c\u0648\u0645!",
}
def tracks(eid,tag):
    t=s.get(B+f'/edits/{eid}/tracks');print(tag,'TRACKS',t.status_code)
    prod=None
    for tr in t.json().get('tracks',[]):
        for r in tr.get('releases',[]):
            print(tag,tr['track'],r.get('status'),r.get('versionCodes'),r.get('name'))
            print(tag,'NOTES',json.dumps(r.get('releaseNotes'),ensure_ascii=False))
            if tr['track']=='production': prod=(tr,r)
    return prod
e=s.post(B+'/edits',json={});print('EDIT_CREATE',e.status_code);eid=e.json()['id']
prod=tracks(eid,'BEFORE')
tr,rel=prod
rel=dict(rel);rel['status']='draft'
rel['releaseNotes']=[{'language':k,'text':v} for k,v in NOTES.items()]
body={'track':'production','releases':[rel]}
r=s.put(B+f'/edits/{eid}/tracks/production',json=body)
print('TRACK_UPDATE',r.status_code,r.text[:600])
v=s.post(B+f'/edits/{eid}:validate',json={})
print('VALIDATE',v.status_code,v.text[:1000])
r=s.post(B+f'/edits/{eid}:commit',params={'changesNotSentForReview':'false'})
print('COMMIT_SEND_FOR_REVIEW',r.status_code,r.text[:600])
e2=s.post(B+'/edits',json={});print('EDIT2',e2.status_code)
if e2.status_code==200:
    eid2=e2.json()['id'];tracks(eid2,'AFTER');s.delete(B+f'/edits/{eid2}')
sys.exit(0 if r.status_code==200 else 1)
