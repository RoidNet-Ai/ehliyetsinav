import sys,os; sys.path.insert(0,'/tmp/frames')
from lib import *
R='/tmp/work/ehliyetsinav'
pal=dict(bg1=(70,10,16),bg2=(198,40,40),accent=(255,193,64),fg=(255,255,255),fg2=(255,222,222))
LAT=f'{R}/assets/fonts/barlow/Barlow-Bold.ttf'; LATR=f'{R}/assets/fonts/barlow/Barlow-Regular.ttf'
ARB=f'{R}/assets/fonts/almarai/Almarai-ExtraBold.ttf'; ARR=f'{R}/assets/fonts/almarai/Almarai-Regular.ttf'
caps={
'tr-TR':[('Ehliyet sınavına hazırlan','Konu konu çalış, sınav tarihini takip et'),('Çıkmış tarzı sorular','Her soruda dört seçenek'),('Yanlışın nedenini gör','Her şık için kısa açıklama'),('Konulara göre çalış','Trafik, ilk yardım, araç tekniği'),('Gerçek sınav gibi deneme','50 soru, 45 dakika'),('İlerlemeni takip et','Doğru oranı ve günlük seri'),('Hedefini kendin belirle','Günlük soru hedefi ve hatırlatıcı'),('Tek dokunuşla 10 soru','Karışık sorularla hızlı tekrar')],
'en-US':[('Prepare for the Turkish driving test','Study by topic and track your exam date'),('Exam-style questions','Four options on every question'),('See why an answer is wrong','A short explanation for each option'),('Study by topic','Traffic, first aid, vehicle technique'),('Mock exams like the real test','50 questions, 45 minutes'),('Track your progress','Accuracy and daily streak'),('Set your own goal','Daily question target and reminder'),('10 questions in one tap','Quick mixed review')],
'ar':[('استعد لامتحان رخصة القيادة التركية','ادرس حسب الموضوع وتابع موعد امتحانك'),('أسئلة بنمط الامتحان','أربعة خيارات لكل سؤال'),('اعرف سبب الخطأ','شرح مختصر لكل خيار'),('ادرس حسب الموضوع','المرور والإسعافات الأولية وتقنية السيارة'),('اختبارات تجريبية كالامتحان','50 سؤالاً في 45 دقيقة'),('تابع تقدمك','نسبة الصواب والسلسلة اليومية'),('حدد هدفك بنفسك','هدف يومي للأسئلة وتذكير'),('10 أسئلة بلمسة واحدة','مراجعة سريعة مختلطة')]}
ft={'tr-TR':('Ehliyet Sınavı 2027','Çıkmış tarzı sorular, deneme ve açıklamalar'),'en-US':('Ehliyet Sınavı 2027','Turkish driving test practice with explanations'),'ar':('امتحان الرخصة التركية 2027','أسئلة واختبارات تجريبية مع الشرح')}
for loc in ('tr-TR','en-US','ar'):
    rtl=loc=='ar'; od=f'{R}/fastlane/metadata/android/{loc}/images'; os.makedirs(od+'/phoneScreenshots',exist_ok=True)
    for i,(t,s) in enumerate(caps[loc],1):
        frame(f'{R}/build/store_shots/tr/{i}.png',t,s,f'{od}/phoneScreenshots/{i:02d}.png',pal,ARB if rtl else LAT,ARR if rtl else LATR,rtl=rtl,lang='ar' if rtl else None,crop_top=0)
    feature(f'{R}/assets/icon/icon.png',ft[loc][0],ft[loc][1],[f'{R}/build/store_shots/tr/1.png',f'{R}/build/store_shots/tr/3.png'],f'{od}/featureGraphic.png',pal,ARB if rtl else LAT,ARR if rtl else LATR,rtl=rtl,lang='ar' if rtl else None)
