import sys

from pathlib import Path
from PIL import Image
sys.path.insert(0,str(Path(__file__).resolve().parent/'store'))
from frame_lib import frame
R=str(Path(__file__).resolve().parent.parent)
pal=dict(bg1=(70,10,16),bg2=(198,40,40),accent=(255,193,64),fg=(255,255,255),fg2=(255,222,222))
ARB=f'{R}/assets/fonts/almarai/Almarai-ExtraBold.ttf'; ARR=f'{R}/assets/fonts/almarai/Almarai-Regular.ttf'
caps=[('استعد لامتحان رخصة القيادة التركية','ادرس حسب الموضوع وتابع موعد امتحانك'),
      ('أسئلة بنمط الامتحان','أربعة خيارات لكل سؤال'),
      ('اعرف سبب الخطأ','شرح مختصر لكل خيار'),
      ('ادرس حسب الموضوع','المرور والإسعافات الأولية وتقنية السيارة'),
      ('اختبارات تجريبية كالامتحان','50 سؤالاً في 45 دقيقة'),
      ('تابع تقدمك','نسبة الصواب والسلسلة اليومية'),
      ('حدد هدفك بنفسك','هدف يومي للأسئلة وتذكير'),
      ('النتيجة باختصار','الصافي والصحيح والخطأ'),
      ('شرح لكل إجابة','كل خيار مشروح: لماذا صح ولماذا خطأ'),
      ('وضع داكن مريح','ادرس في الليل بلا إجهاد للعين')]
slots=['01_home','05_quiz_question','06_quiz_wrong_explained','02_topics','03_deneme','04_stats','09_plan','08_results','07_quiz_math_correct','10_dark_home']
for kind,W,H,S,phone,ext in (('phone',1290,2796,1.5,900,'png'),('ipad',2064,2752,1.55,1300,'jpg')):
    base=f'{R}/build/store_shots_ios/ar' if kind=='phone' else f'{R}/build/store_shots_ipad/ar'
    outdir=f'{R}/store/frames/apple/ar' if kind=='phone' else f'{R}/store/frames/apple/ipad/ar'
    for i,(t,s) in enumerate(caps,1):
        frame(f'{base}/{slots[i-1]}.png',t,s,f'{outdir}/{i:02d}.{ext}',pal,ARB,ARR,rtl=True,lang='ar',W=W,H=H,phone_w=phone,S=S)
    print(kind,'done')
