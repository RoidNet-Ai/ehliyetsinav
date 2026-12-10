/// Every piece of UI text the app shows, in one place, in each language it
/// ships. Turkish is the default: a key that a locale has not filled in yet
/// falls back to its Turkish text rather than to an empty box.
///
/// The keys are derived from the Turkish source text so the extraction can be
/// checked against the widgets, one key per literal, and so the scan test that
/// follows can prove no Turkish literal is left outside this file.
library;

/// Languages the app renders. Turkish is first: it is the default and the
/// fallback for anything a translation is missing.
enum AppLang { tr, ar, en }

const kAppLangs = AppLang.values;

const kLangNames = <AppLang, String>{
  AppLang.tr: 'Türkçe',
  AppLang.ar: 'العربية',
  AppLang.en: 'English',
};

/// Turkish: the source text, byte for byte as the widgets already show it.
const kTr = <String, String>{
  '10_karisik_soru_coz': '10 karışık soru çöz',
  '50_soru_45_dakika_gercek_sinav_duzeninde': '50 soru, 45 dakika, gerçek sınav düzeninde',
  'ar': 'AR',
  'abonelik_donem_bitiminden_en_az_24_saat': 'Abonelik, dönem bitiminden en az 24 saat önce iptal edilmezse ',
  'ana_sayfa': 'Ana Sayfa',
  'arkadaslarinla_paylas': 'Arkadaşlarınla paylaş',
  'ayarlar': 'Ayarlar',
  'acik': 'Açık',
  'bitir': 'Bitir',
  'bize_yaz': 'Bize yaz',
  'bu_islem_geri_alinamaz': 'Bu işlem geri alınamaz.',
  'bu_konuda_soru_coz': 'Bu konuda soru çöz',
  'bugun_icin_ucretsiz_soru_hakkin_doldu_bi': 'Bugün için ücretsiz soru hakkın doldu. Bir video izleyip 10 soru daha açabilirsin.',
  'bugunluk_bonus_bitti': 'Bugünlük bonus bitti',
  'bugunluk_bonus_bitti_gece_yarisi_yenilen': 'Bugünlük bonus bitti, gece yarısı yenilenir.',
  'bugunun_ehliyet_plani_hazir': 'Bugünün ehliyet planı hazır',
  'bugunun_plani': 'Bugünün planı',
  'bugunun_tekrari': 'Bugünün tekrarı',
  'deneme': 'Deneme',
  'deneme_sinavi': 'Deneme sınavı',
  'denemeyi_baslat': 'Denemeyi başlat',
  'denemeyi_bitir': 'Denemeyi bitir',
  'ders_notu': 'Ders notu',
  'devam_et': 'Devam et',
  'diger_uygulamalarimiz': 'Diğer uygulamalarımız',
  'en': 'EN',
  'ehliyet_sinavi_2027': 'Ehliyet Sınavı 2027',
  'en_zayif_konun': 'En zayıf konun',
  'genel_kavramlardir_resmi_metin_yerine_ge': 'Genel kavramlardır; resmî metin yerine geçmez.',
  'gizlilik_politikasi': 'Gizlilik Politikası',
  'gizlilik_politikasi_2': 'Gizlilik politikası',
  'gizlilik_secenekleri_yuklenemedi': 'Gizlilik seçenekleri yüklenemedi.',
  'gunluk_hatirlatici': 'Günlük hatırlatıcı',
  'gunluk_soru_hedefi': 'Günlük soru hedefi',
  'gunluk_ucretsiz_soru_bitti': 'Günlük ücretsiz soru bitti',
  'henuz_deneme_yok': 'Henüz deneme yok',
  'henuz_deneme_cozmedin_ilk_denemeni_coz_p': 'Henüz deneme çözmedin. İlk denemeni çöz, puanların burada görünsün.',
  'hepsi_dogru_harika': 'Hepsi doğru. Harika!',
  'her_numara_hep_ayni_50_soruyu_verir_3_an': 'Her numara hep aynı 50 soruyu verir (3 animasyonlu senaryo dahil). İlerlemeni karşılaştırmak için aynı denemeyi tekrar çözebilirsin.',
  'kal': 'Kal',
  'kaldigin_yerden_devam_et': 'Kaldığın yerden devam et',
  'karisik_sorular': 'Karışık sorular',
  'kendi_calisma_dogrulugun': 'Kendi çalışma doğruluğun',
  'konu_kilitli': 'Konu kilitli',
  'konular': 'Konular',
  'koyu': 'Koyu',
  'kullanim_kosullari': 'Kullanım Koşulları',
  'kullanim_kosullari_2': 'Kullanım koşulları',
  'mavi_arac_sensin': 'Mavi araç: sensin',
  'plan_cozdugun_sorulardan_ve_sinav_tarihi': 'Plan, çözdüğün sorulardan ve sınav tarihinden cihazında hesaplanır. Hatırlatıcıyı Ayarlar bölümünden açabilirsin.',
  'planlar_su_an_yuklenemedi_internet_bagla': 'Planlar şu an yüklenemedi. İnternet bağlantını kontrol edip tekrar dene.',
  'pro': 'Pro',
  'pro_yu_gor': 'Pro\\\'yu gör',
  'reklam': 'Reklam',
  'reklam_gizlilik_secenekleri': 'Reklam gizlilik seçenekleri',
  'reklam_izle': 'Reklam izle',
  'reklam_su_anda_hazir_degil_birazdan_tekr': 'Reklam şu anda hazır değil. Birazdan tekrar dene.',
  'saati_degistir': 'Saati değiştir',
  'satin_alimlari_geri_yukle': 'Satın alımları geri yükle',
  'sistem': 'Sistem',
  'sonuc': 'Sonuç',
  'soru_acilmadi_reklam_tamamlanmadi': 'Soru açılmadı: reklam tamamlanmadı.',
  'sorular_ve_aciklamalar_bu_uygulama_icin': 'Sorular ve açıklamalar bu uygulama için özgün olarak hazırlanmıştır. ',
  'sozluk': 'Sözlük',
  'sifirla': 'Sıfırla',
  'sik_gecen_terimlerin_kisa_aciklamalari': 'Sık geçen terimlerin kısa açıklamaları',
  'sinav_tarihi': 'Sınav tarihi',
  'sinav_tarihini_sec': 'Sınav tarihini seç',
  'tr': 'TR',
  'tamam': 'Tamam',
  'tek_seferlik_hos_geldin_teklifi': 'Tek seferlik hoş geldin teklifi',
  'tekrar_dene': 'Tekrar dene',
  'tekrar_oynat': 'Tekrar oynat',
  'terim_ara': 'Terim ara',
  'tum_istatistikler_bu_cihazdan_silinir': 'Tüm istatistikler bu cihazdan silinir',
  'uygulamayi_puanla': 'Uygulamayı puanla',
  'vazgec': 'Vazgeç',
  'video_izle_10_soru_daha': 'Video izle, 10 soru daha',
  'whatsapp': 'WhatsApp',
  'yanlis_sorun_yok': 'Yanlış sorun yok',
  'yanlis_yaptigin_sorular_burada_toplanir': 'Yanlış yaptığın sorular burada toplanır. Doğru çözünce listeden çıkar.',
  'yanlislar_dogruyu_goturmez_gecme_puani_7': 'Yanlışlar doğruyu götürmez, geçme puanı 70',
  'yanlislarim': 'Yanlışlarım',
  'bugun_cozulen': 'bugün çözülen',
  'dogru_orani': 'doğru oranı',
  'gun_seri': 'gün seri',
  'calisma_planin': 'Çalışma planın',
  'cozdugun_sorularin_son_sonuclarina_dayan': 'Çözdüğün soruların son sonuçlarına dayanan bir doğruluk oranıdır. Gerçek sınav sonucunu öngörmez.',
  'cik': 'Çık',
  'cikmak_istiyor_musun': 'Çıkmak istiyor musun?',
  'cikmak_icin_tekrar_geri_bas': 'Çıkmak için tekrar geri bas',
  'onceki_soru': 'Önceki soru',
  'cozulen_soru': 'çözülen soru',
  'ilerleme_sifirlansin_mi': 'İlerleme sıfırlansın mı?',
  'ilerlemeyi_sifirla': 'İlerlemeyi sıfırla',
  'ilk_yardim_icerigi_sinav_hazirligi_icind': 'İlk yardım içeriği sınav hazırlığı içindir, ',
  'istatistik': 'İstatistik',
  'simdi_degil': 'Şimdi değil',
  'simdi_degil_ucretsiz_devam_et': 'Şimdi değil, ücretsiz devam et',
};

/// Arabic. Written as UI text, not translated word for word.
const kAr = <String, String>{};

/// English.
const kEn = <String, String>{};

class S {
  const S(this.lang);

  final AppLang lang;

  /// The text for [key] in this language, or its Turkish text when the
  /// translation is still missing, so a half-filled table can never show a
  /// blank label.
  String t(String key) {
    switch (lang) {
      case AppLang.ar:
        return kAr[key] ?? kTr[key] ?? key;
      case AppLang.en:
        return kEn[key] ?? kTr[key] ?? key;
      case AppLang.tr:
        return kTr[key] ?? key;
    }
  }
}
