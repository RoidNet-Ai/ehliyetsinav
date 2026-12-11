from bank_guard import guard  # refuses a build that would lose a shipped question
import json, importlib
mods = [('tr', ['content_trafik1','content_trafik2','content_trafik3','content_trafik4','content_trafik5','content_trafik6','content_trafik7','content_trafik8','content_trafik9','content_trafik10']),
        ('iy', ['content_ilkyardim1','content_ilkyardim2','content_ilkyardim3','content_ilkyardim4','content_ilkyardim5','content_ilkyardim6','content_ilkyardim7']),
        ('at', ['content_aracteknigi1','content_aracteknigi2','content_aracteknigi3','content_aracteknigi4','content_aracteknigi5']),
        ('ta', ['content_adap1','content_adap2','content_adap3'])]
subj = {'tr':'trafik','iy':'ilkyardim','at':'aracteknigi','ta':'adap'}
out = []
for prefix, files in mods:
    n = 0
    for f in files:
        m = importlib.import_module(f)
        for row in m.Q:
            n += 1
            if len(row) == 6:
                topic, q, opts, ans, exp, oexp = row
                assert len(oexp) == 4
            else:
                topic, q, opts, ans, exp = row
                # retrofit: correct option carries the rule; wrong ones point to it
                oexp = [exp if i == ans else f'Yanlış seçenek. {exp}'
                        for i in range(4)]
            out.append({'id': f'{prefix}{n:03d}', 'subject': subj[prefix],
                        'topic': topic, 'q': q, 'options': opts,
                        'answer': ans, 'explanation': exp,
                        'optionExplanations': oexp})
guard('../assets/data/questions.json', out)
json.dump(out, open('../assets/data/questions.json','w'), ensure_ascii=False, indent=0)
from collections import Counter
print(len(out), Counter(q['subject'] for q in out))
