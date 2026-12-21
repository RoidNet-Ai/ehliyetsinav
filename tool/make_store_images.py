import sys,os
from pathlib import Path
HERE=Path(__file__).resolve().parent
R=str(HERE.parent)
sys.path.insert(0,str(HERE/'store'))
from frame_lib import frame, feature
pal=dict(bg1=(70,10,16),bg2=(198,40,40),accent=(255,193,64),fg=(255,255,255),fg2=(255,222,222))
LAT=f'{R}/assets/fonts/barlow/Barlow-Bold.ttf'; LATR=f'{R}/assets/fonts/barlow/Barlow-Regular.ttf'
ARB=f'{R}/assets/fonts/almarai/Almarai-ExtraBold.ttf'; ARR=f'{R}/assets/fonts/almarai/Almarai-Regular.ttf'
# Ten captions, in the order the App Store set shows them (tool/make_apple_images.py).
caps={
'tr-TR':[('Ehliyet sınavına hazırlan','Konu konu çalış, sınav tarihini takip et'),('Çıkmış tarzı sorular','Her soruda dört seçenek'),('Yanlışın nedenini gör','Her şık için kısa açıklama'),('Konulara göre çalış','Trafik, ilk yardım, araç tekniği'),('Gerçek sınav gibi deneme','50 soru, 45 dakika'),('İlerlemeni takip et','Doğru oranı ve günlük seri'),('Hedefini kendin belirle','Günlük soru hedefi ve hatırlatıcı'),('Sonuç ekranı','Net, doğru ve yanlış dökümü'),('Her cevabın açıklaması','Her şık neden doğru, neden yanlış'),('Gece için koyu tema','Karanlıkta gözü yormayan okuma')],
'en-US':[('Prepare for the Turkish driving test','Study by topic and track your exam date'),('Exam-style questions','Four options on every question'),('See why an answer is wrong','A short explanation for each option'),('Study by topic','Traffic, first aid, vehicle technique'),('Mock exams like the real test','50 questions, 45 minutes'),('Track your progress','Accuracy and daily streak'),('Set your own goal','Daily question target and reminder'),('Results at a glance','Net score, right and wrong'),('Every answer explained','Why each option is right or wrong'),('A dark screen for night','Easy on the eyes after dark')],
'ar':[('استعد لامتحان رخصة القيادة التركية','ادرس حسب الموضوع وتابع موعد امتحانك'),('أسئلة بنمط الامتحان','أربعة خيارات لكل سؤال'),('اعرف سبب الخطأ','شرح مختصر لكل خيار'),('ادرس حسب الموضوع','المرور والإسعافات الأولية وتقنية السيارة'),('اختبارات تجريبية كالامتحان','50 سؤالاً في 45 دقيقة'),('تابع تقدمك','نسبة الصواب والسلسلة اليومية'),('حدد هدفك بنفسك','هدف يومي للأسئلة وتذكير'),('النتيجة باختصار','الصافي والصحيح والخطأ'),('شرح لكل إجابة','كل خيار مشروح: لماذا صح ولماذا خطأ'),('وضع داكن مريح','ادرس في الليل بلا إجهاد للعين')]}
ft={'tr-TR':('Ehliyet Sınavı 2027','Çıkmış tarzı sorular, deneme ve açıklamalar'),'en-US':('Ehliyet Sınavı 2027','Turkish driving test practice with explanations'),'ar':('امتحان الرخصة التركية 2027','أسئلة واختبارات تجريبية مع الشرح')}
# The renderer names its frames; this is which screen each store slot shows.
# Every locale reads its own render, so an Arabic listing gets Arabic screens.
# Ten slots: the same ten screens the App Store set shows (tool/make_apple_images.py).
slots=['01_home','05_quiz_question','06_quiz_wrong_explained','02_topics',
       '03_deneme','04_stats','09_plan','08_results','07_quiz_math_correct','10_dark_home']
# Play takes eight phone screenshots; the App Store takes ten. One fixed count
# for both stores was the mistake that put ten frames in a Play folder, so the
# Play set picks its eight by caption index instead of truncating the list:
# 03 and 09 say the same thing ("see why an answer is wrong" / "every answer
# explained"), so 09 - the reworded one - keeps the place and 03 goes; 06
# (progress and streak) is the weakest of the rest. 09 and 10 are kept because
# they are the two frames that used to carry a price claim.
play_keep=[0,1,8,3,4,6,7,9]
for loc,raw in (('tr-TR','tr'),('en-US','en'),('ar','ar')):
    rtl=loc=='ar'; od=f'{R}/fastlane/metadata/android/{loc}/images'; os.makedirs(od+'/phoneScreenshots',exist_ok=True)
    for i,ci in enumerate(play_keep,1):
        t,s=caps[loc][ci]
        frame(f'{R}/build/store_shots/{raw}/{slots[ci]}.png',t,s,f'{od}/phoneScreenshots/{i:02d}.png',pal,ARB if rtl else LAT,ARR if rtl else LATR,rtl=rtl,lang='ar' if rtl else None,crop_top=0)
    feature(f'{R}/assets/icon/icon.png',ft[loc][0],ft[loc][1],[f'{R}/build/store_shots/{raw}/01_home.png',f'{R}/build/store_shots/{raw}/06_quiz_wrong_explained.png'],f'{od}/featureGraphic.png',pal,ARB if rtl else LAT,ARR if rtl else LATR,rtl=rtl,lang='ar' if rtl else None)
