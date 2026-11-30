import 'package:material_ui/material_ui.dart';

/// Short plain-language glossary of driving-test terms. Original wording,
/// general concepts only. Turkish text is app-team written and not
/// native-reviewed.
const List<(String, String)> kGlossary = [
  ('Geçiş üstünlüğü', 'Belirli koşullarda bir araca öncelikle geçme hakkı verilmesi.'),
  ('Kavşak', 'İki ya da daha çok yolun birleştiği veya kesiştiği yer.'),
  ('Durma', 'Aracın, yolcu indirip bindirmek veya yük almak için kısa süre beklemesi.'),
  ('Park', 'Aracın sürücü başında olsun olmasın, bir süre hareketsiz bırakılması.'),
  ('Takip mesafesi', 'Öndeki araçla aranızda bırakmanız gereken güvenli boşluk.'),
  ('Duraklama', 'Aracın kısa süre ve sürücü başında beklemesi.'),
  ('Yaya geçidi', 'Yayaların yolu karşıdan karşıya geçmesi için ayrılmış işaretli bölüm.'),
  ('Şerit', 'Taşıtların tek sıra halinde gitmesi için yolun uzunlamasına bölünmüş kısmı.'),
  ('Dönel kavşak', 'Araçların ada çevresinde tek yönde döndüğü kavşak türü.'),
  ('Alkollü araç kullanma', 'Kanda alkol bulunan kişinin araç sürmesi; kural ihlali ve ciddi risktir.'),
  ('Emniyet kemeri', 'Çarpışma anında yolcuyu koltukta tutan güvenlik donanımı.'),
  ('Hız sınırı', 'Yol, hava ve araç durumuna göre aşılmaması gereken en yüksek hız.'),
  ('Fren mesafesi', 'Frene basıldığı andan aracın durduğu ana kadar aldığı yol.'),
  ('Duraksama mesafesi', 'Tehlikeyi fark ettiğiniz an ile frene bastığınız an arasında alınan yol.'),
  ('Durma mesafesi', 'Duraksama ve fren mesafelerinin toplamı.'),
  ('Park freni', 'Aracı duruşta sabit tutmak için kullanılan el veya ayak freni.'),
  ('ABS', 'Sert frenlemede tekerleklerin kilitlenmesini önlemeye yardımcı sistem.'),
  ('Kaza tutanağı', 'Kazanın tarafları ve durumu hakkında düzenlenen yazılı kayıt.'),
  ('Trafik levhası', 'Yolcuya kural, uyarı veya bilgi veren işaret.'),
  ('Yol çizgisi', 'Yüzeye çizilerek sürücüye kural ve yönlendirme bildiren işaret.'),
  ('İlk yardım', 'Sağlık ekibi gelene kadar yaralıya yapılan ilk, hayat kurtarmaya yönelik müdahale.'),
  ('Kurtarma pozisyonu', 'Bilinci kapalı ama nefes alan kişinin hava yolunu açık tutan yatış biçimi.'),
  ('Motor yağı', 'Motorun hareketli parçalarını yağlayan ve soğutmaya yardım eden sıvı.'),
  ('Akü', 'Aracın elektrik sistemine ve marş motoruna güç veren depo.'),
  ('Lastik diş derinliği', 'Lastik yüzeyindeki desenin derinliği; yol tutuşu için önemlidir.'),
];

class GlossaryPage extends StatefulWidget {
  const GlossaryPage({super.key});

  @override
  State<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends State<GlossaryPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final items = [
      for (final e in kGlossary)
        if (q.isEmpty ||
            e.$1.toLowerCase().contains(q) ||
            e.$2.toLowerCase().contains(q))
          e,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Sözlük')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                key: const Key('glossary_search'),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Terim ara',
                ),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  for (final e in items)
                    Card(
                      child: ListTile(
                        title: Text(e.$1),
                        subtitle: Text(e.$2),
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Genel kavramlardır; resmî metin yerine geçmez. Metinler uygulama ekibince yazılmıştır, ana dili Türkçe olan biri tarafından gözden geçirilmemiştir.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
