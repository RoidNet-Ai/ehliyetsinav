import json, importlib
mods = [('tr', ['content_trafik1','content_trafik2','content_trafik3','content_trafik4']),
        ('iy', ['content_ilkyardim1','content_ilkyardim2','content_ilkyardim3','content_ilkyardim4']),
        ('at', ['content_aracteknigi1','content_aracteknigi2','content_aracteknigi3']),
        ('ta', ['content_adap1'])]
subj = {'tr':'trafik','iy':'ilkyardim','at':'aracteknigi','ta':'adap'}
out = []
for prefix, files in mods:
    n = 0
    for f in files:
        m = importlib.import_module(f)
        for topic, q, opts, ans, exp in m.Q:
            n += 1
            out.append({'id': f'{prefix}{n:03d}', 'subject': subj[prefix],
                        'topic': topic, 'q': q, 'options': opts,
                        'answer': ans, 'explanation': exp})
json.dump(out, open('../assets/data/questions.json','w'), ensure_ascii=False, indent=0)
from collections import Counter
print(len(out), Counter(q['subject'] for q in out))
