# CampusCafe Veritabanı Projesi — Onarım ve Tamamlama Planı

Bu proje, `db_CampusCafe` SQL Server veritabanı üzerinde çalışan bir kampüs kafesi yönetim sistemidir (ürün/kategori, müşteri, sipariş, stok, ödeme, çalışan, durum geçmişi). Klasörde uygulama katmanı yoktur; yalnızca T-SQL scriptleri ve `diyagram.png` bulunmaktadır.

> **Durum:** 1–13 arasındaki adımlar tamamlandı ve dosyalara uygulandı. Adım 14 (isteğe bağlı sütun adlandırma) kullanıcı talimatıyla atlandı. 13 SQL dosyası tam yedek alındıktan sonra `db_CampusCafe` veritabanına README sırasıyla uygulandı; stok ve fiyat sabitliği testleri çalıştırılıp test verisi geri alındı.

## Çalışma Kuralları

- Bu çalışmada kullanıcı onayıyla 1–13 arası adımlar sırayla tamamlandı; her adım için ayrı onay bekleme kuralı bu çalışma için geçersiz kılındı.
- Mevcut tablo ve procedure isimleri değiştirilmedi.
- Tamamlanan adım `- [x]` yapıldı ve altına kısa bir `Yapılan:` notu eklendi.
- SQL dosyaları düzenlendi ve tam yedek sonrası `db_CampusCafe` veritabanına uygulandı; `sqlcmd -I` (`QUOTED_IDENTIFIER ON`) kullanıldı.
- Mevcut `diyagram.png` korundu.

---

## Aşama 1 — Kritik Hatalar ve Çakışmalar

- [x] Adım 1: `02_urun_procedure.sql` içindeki sözdizimi hatasını düzelt ve çift tanımlı procedure'leri temizle.
  - Kapatılmamış `/*` bloğu ve yorum satırı olmayan `EXEC sp_UrunListele;` satırı kaldırılacak/düzeltilecek.
  - `sp_UrunGuncelle` ve `sp_UrunSil` yalnızca bir yerde tanımlı kalacak; **01'deki korumalı `sp_UrunSil` esas alınacak**.
  - `02_urun_procedure.sql` içinde yalnızca benzersiz tanımlar (`sp_UrunListele`, `sp_UrunEkle`) bırakılacak; `sp_UrunGuncelle`/`sp_UrunSil` kopyaları kaldırılacak.
  - Dosya derleme hatası vermeden çalışacak hale getirilecek.
  - Yapılan: `02_urun_procedure.sql` yeniden yazıldı; kapatılmamış yorum ve aktif `EXEC` kaldırıldı, yalnızca `sp_UrunListele` ve `sp_UrunEkle` bırakıldı. `sp_UrunGuncelle` ve korumalı `sp_UrunSil` tanımları `01_urun_kategori_crud.sql` içinde tek kaynak olarak kaldı.

- [x] Adım 2: Çalıştırma sırasını belirle ve çakışan/tekrarlanan dosyaları temizle.
  - Birebir kopya olan `01_urun_kategori_crud (1).sql` kaldırılacak (içerik aynı, SHA-256 doğrulandı).
  - `03_trigger_index.sql` ile `06_stok_takip_trigger.sql` arasındaki trigger/prosedür tekrarları giderilecek; her tanımın tek bir kaynağı olacak (nihai stok trigger'ları ve `sp_SiparisEkle`/`sp_SiparisSil` sürümleri 06'da kalacak, 03'te yalnızca güncel index'ler bırakılacak).
  - Hedef çalıştırma sırası README'ye yazılacak:
    1. `00_sema.sql`
    2. `00_iliskiler.sql`
    3. `00_ornek_veri.sql`
    4. `01_urun_kategori_crud.sql`
    5. `02_urun_procedure.sql`
    6. `02_musteri_siparis_crud.sql`
    7. `03_trigger_index.sql`
    8. `04_ozel_sorgular.sql`
    9. `05_yeni_tablolar.sql`
    10. `08_sema_guncellemeleri.sql`
    11. `06_stok_takip_trigger.sql`
    12. `07_yeni_tablo_crud_view.sql`
    13. `09_trigger_gelistirmeleri.sql`
  - Her script'in başka bir script'e bağımlılığı kontrol edilecek; eski `sp_SiparisSil` tanımının yeni tablolar eklendikten sonra FK hatası vermemesi için 06'daki sürümün son söz olması sağlanacak.
  - Yapılan: `01_urun_kategori_crud (1).sql` silindi. `03_trigger_index.sql` yalnızca PK dışı index'ler kalacak şekilde sadeleştirildi; trigger tanımları 06 ve 09'a bırakıldı. Nihai çalıştırma sırası; yeni `08_sema_guncellemeleri.sql` (05'ten sonra, 06'dan önce) ve `09_trigger_gelistirmeleri.sql` (en sonda) dosyalarıyla güncellendi. `02_musteri_siparis_crud.sql` içindeki eski `sp_SiparisEkle`/`sp_SiparisSil` kopyaları da 5. adımda dosya düzenlenirken kaldırıldı.

- [x] Adım 3: Tüm `.sql` dosyalarını UTF-8 BOM'lu kaydet ve dosya adındaki Türkçe karakter hatasını düzelt.
  - Tüm `.sql` dosyaları UTF-8 (BOM'lu) olarak yeniden kaydedilecek; SSMS/`sqlcmd` ortamında `N'Çıkış'`, `N'Giriş'`, `N'Şeker'` gibi Türkçe metinlerin bozulması engellenecek.
  - `02_müşteri_siparis_crud.sql` dosya adındaki "müşteri" yazım hatası düzeltilecek (`02_musteri_siparis_crud.sql` gibi ASCII-güvenli ad tercih edilecek).
  - README'deki çalıştırma sırası yeni dosya adına göre güncellenecek.
  - Yapılan: Dosya `02_musteri_siparis_crud.sql` olarak yeniden adlandırıldı. Mevcut tüm `.sql` dosyaları UTF-8 BOM'lu kaydedildi; sonraki adımlarda dosyalar yeniden yazıldıkça BOM kontrolü tekrar yapılacak.

## Aşama 2 — Şema, Veri ve Stok Tutarlılığı

- [x] Adım 4: Temel şema ve örnek veri scriptlerini oluştur (`00_sema.sql`, `00_ornek_veri.sql`).
  - `00_sema.sql`: gerekirse `CREATE DATABASE db_CampusCafe` ve temel tablolar (`Kategori`, `Urun`, `Musteri`, `Siparis`, `SiparisDetay`) mevcut procedure/view tanımlarıyla uyumlu kolon tipleri, `IDENTITY`, `NOT NULL` ve PK'lerle oluşturulacak; script tekrar çalıştırılabilir (idempotent) olacak.
  - `00_ornek_veri.sql`: 06'daki tariflerin eşleşmesi için en az `Latte`, `Americano`, `Cheesecake`, `Brownie`, `Limonata` ürünleri; örnek kategori, müşteri (ve gerekli diğer temel kayıtlar) eklenecek; tekrar çalıştırmada çift kayıt oluşmayacak.
  - Temel tablolar `00_iliskiler.sql` çalışmadan önce var olacak; proje sıfırdan kurulabilir hale gelecek.
  - Yapılan: `00_sema.sql` ve `00_ornek_veri.sql` oluşturuldu. `00_sema.sql` veritabanını ve 5 temel tabloyu idempotent oluşturuyor; `SiparisDetay.BirimFiyat` yeni şemada var, mevcut veritabanında yoksa eklenip eski kayıtlar `Urun.Fiyat` ile dolduruluyor. `00_ornek_veri.sql` 3 kategori, 5 tarif ürünü ve 3 örnek müşteri ekliyor (tekrar çalıştırılabilir). `00_iliskiler.sql` idempotent hale getirildi ve eksik `FK_Urun_Kategori` ilişkisi eklendi.

- [x] Adım 5: `SiparisDetay` tablosuna `BirimFiyat` ekle ve tüm bağımlı sorguları güncelle.
  - `SiparisDetay.BirimFiyat DECIMAL(8,2) NOT NULL` kolonu eklenecek; mevcut satırlar `Urun.Fiyat` ile doldurulacak (geçiş scripti/`DEFAULT 0` + `UPDATE`).
  - `sp_SiparisDetayEkle` sipariş anındaki `Urun.Fiyat` değerini `BirimFiyat` olarak kaydedecek.
  - `sp_SiparisListele`, `sp_SiparisDetayListele`, `vw_SiparisOzet` ve ilgili tutar hesapları `u.Fiyat` yerine `d.BirimFiyat` kullanacak.
  - Ürün fiyatı sonradan değişse bile geçmiş sipariş tutarları sabit kalacak (kabul kriteri).
  - Yapılan: Kolon ekleme/doldurma `00_sema.sql` içinde güvenli geçişle yapıldı. `02_musteri_siparis_crud.sql` içinde `sp_SiparisDetayEkle` birim fiyatı `Urun.Fiyat`'tan alıp kaydediyor; `sp_SiparisListele` ve `sp_SiparisDetayListele` tutarları `d.BirimFiyat` ile hesaplıyor. Eski `sp_SiparisEkle`/`sp_SiparisSil` kopyaları kaldırıldı (06'da tanımlı). `sp_SiparisDetayGuncelle` adet doğrulaması eklendi. `07_yeni_tablo_crud_view.sql` içindeki `vw_SiparisOzet` de `d.BirimFiyat` kullanacak şekilde güncellendi.

- [x] Adım 6: `SiparisDetay` için `AFTER UPDATE` trigger ekle (adet farkı stoğa yansısın).
  - `Adet` değişiminde `fark = inserted.Adet - deleted.Adet` hesaplanacak; fark pozitifse ürün ve malzeme stoğundan düşülecek, negatifse iade edilecek.
  - `UrunID` değişimi de doğru yönetilecek (eski ürün/malzemeler iade, yeni ürün/malzemeler düşüm).
  - Yetersiz stok durumunda işlem geri alınacak ve `THROW` ile hata verilecek.
  - Malzeme stoğu değişimleri `StokHareket` tablosuna uygun `Tip` (`Giriş`/`Çıkış`) ve `SiparisID` ile yazılacak.
  - `sp_SiparisDetayGuncelle` ile adet artırma/azaltma testleri stok tutarlılığını koruyacak (kabul kriteri).
  - Yapılan: `06_stok_takip_trigger.sql` içine `trg_SiparisDetay_StokGuncelle` (`AFTER UPDATE`) eklendi. Sadece `Adet` veya `UrunID` gerçekten değişen satırlar `@Degisen` tablosuna alınıyor; eski ürün/adet iade edilip yeni ürün/adet düşülüyor, ürün stoğu + malzeme stoğu + `StokHareket` (eski için `Giriş`, yeni için `Çıkış`) güncelleniyor. Negatif stokta `ROLLBACK` + `THROW 50001` yapılıyor.

- [x] Adım 7: `StokHareket` güncelle/sil prosedürlerinde `SiparisID` dolu kayıtları koru.
  - `sp_StokHareketGuncelle` ve `sp_StokHareketSil`: ilgili kaydın `SiparisID` değeri `NULL` değilse `THROW` ile engellenecek ("Sipariş kaynaklı stok hareketi düzenlenemez/silinemez").
  - Yalnızca manuel (`SiparisID IS NULL`) hareketler düzenlenebilecek/silinebilecek.
  - Sipariş silme sırasında `SiparisID`'nin `NULL`'a çekilmesiyle oluşabilecek "kaynağı belirsiz manuel kayıt" riski kontrol edilecek; gerekiyorsa sipariş kaynaklı satırların izlenebilirliği korunacak (mevcut tablo/prosedür adları değiştirilmeden).
  - Çift stok iadesi/çift düşüm senaryosu test edilecek.
  - Yapılan: `StokHareket` tablosuna `Kaynak` sütunu eklendi (`Manuel`/`Sipariş`, `CK_StokHareket_Kaynak` ve varsayılan `DF_StokHareket_Kaynak`). 06'daki tüm stok trigger'ları `Kaynak = N'Sipariş'` yazıyor; `sp_StokHareketEkle` `N'Manuel'` yazıyor. `sp_StokHareketGuncelle` ve `sp_StokHareketSil`, `SiparisID IS NOT NULL OR Kaynak = N'Sipariş'` olan kayıtları `THROW 50014` ile reddediyor. Böylece `sp_SiparisSil` `SiparisID`'yi `NULL` yapsa bile kayıt korunuyor. `sp_StokHareketListele` çıktısına `Kaynak` eklendi. Mevcut veritabanları için `Kaynak` sütunu geçişi `08_sema_guncellemeleri.sql` içinde yapıldı.

- [x] Adım 8: `06_stok_takip_trigger.sql` içindeki tarif eklemede 0 satır eklenirse hata fırlat.
  - Beklenen ürün–içerik eşleşmelerinden eksik olan varsa (ürün veya içerik bulunamadıysa) sessiz geçiş yerine açıklayıcı `THROW` verilecek.
  - Tekrar çalıştırmada kayıtlar zaten varsa hata verilmeyecek (idempotent davranış korunacak); kontrol `@@ROWCOUNT` yerine eksik eşleşme kontrolüyle yapılacak.
  - Hata mesajı eksik ürün/içerik adlarını belirtecek.
  - Yapılan: Tarifler `@BeklenenTarif` tablo değişkenine alındı; ekleme sonrası beklenen tüm ürün–içerik çiftlerinin `UrunIcerik`'te olup olmadığı kontrol ediliyor. Eksik varsa hangi çiftlerin eksik olduğunu içeren mesajla `THROW 50013` fırlatılıyor; tüm tarifler mevcutsa tekrar çalıştırmada hata vermiyor.

- [x] Adım 9: `sp_UrunSil` içinde `UrunIcerik` kontrolü ekle.
  - 01'deki korumalı `sp_UrunSil`'e `IF EXISTS (SELECT 1 FROM UrunIcerik WHERE UrunID = @UrunID) THROW ...` kontrolü eklenecek.
  - Ürün siparişlerde veya tariflerde kullanılıyorsa silinemeyecek; FK hatası yerine anlaşılır hata mesajı dönecek.
  - 02'deki korumasız kopyanın kaldırıldığı doğrulanacak.
  - Yapılan: `01_urun_kategori_crud.sql` içindeki `sp_UrunSil` prosedürüne `UrunIcerik` kontrolü eklendi (`THROW 50009`). `02_urun_procedure.sql` içinde kopya/korumasız `sp_UrunSil` kalmadığı doğrulandı.

## Aşama 3 — Kısıtlar, Index'ler ve Doğrulamalar

- [x] Adım 10: `CHECK` kısıtlarını ekle ve `sp_OdemeEkle` / `sp_StokHareketEkle` doğrulamalarını tamamla.
  - CHECK kısıtları: `SiparisDetay.Adet > 0`, `UrunIcerik.Miktar > 0`, `Urun.Fiyat >= 0`, `StokHareket.Miktar > 0`, `Odeme.Tutar > 0`, `Tip IN (N'Giriş', N'Çıkış')`, `Durum` izin verilen durumlar (`Alındı`, `Hazırlanıyor`, `Hazır`, `Teslim Edildi`, `İptal`), `OdemeTipi` izin verilen ödeme tipleri (`Nakit`, `Kart`, `QR`, `Ticket`). Stok sütunlarına CHECK eklenmedi; mevcut trigger'lar önce düşürüp sonra negatif kontrolüyle geri aldığı için çakışma olmaması ve mevcut akışın korunması amaçlandı.
  - Mevcut uyumsuz veri varsa kısıt eklenmeden önce temizlenecek/raporlanacak.
  - `sp_OdemeEkle`: tutar > 0, sipariş var mı, ödeme tipi geçerli mi, aşırı ödeme kontrolü (sipariş toplamı ile karşılaştırma) eklenecek.
  - `sp_StokHareketEkle`: miktar > 0, `Tip` yalnızca `Giriş`/`Çıkış`, `IcerikID` var mı, stok eksiye düşüyor mu kontrolleri eklenecek.
  - İlgili diğer ekleme/güncelleme prosedürlerinde de (`Adet <= 0` vb.) tutarlı doğrulamalar yapılacak.
  - Yapılan: CHECK kısıtları yeni kurulum için `00_sema.sql` + `05_yeni_tablolar.sql` içine, mevcut kurulumlar için `08_sema_guncellemeleri.sql` içine eklendi (`CK_*` isimleriyle idempotent). `08` ayrıca eski `StokHareket` tablosuna `Kaynak` sütununu ekleyip sipariş kaynaklı satırları `Sipariş` olarak işaretliyor. `sp_OdemeEkle`/`sp_OdemeGuncelle` tutar, tip, sipariş varlığı ve toplam ödeme aşımı kontrolleriyle; `sp_StokHareketEkle` miktar, tip, içerik ve negatif stok kontrolleriyle güncellendi. `sp_SiparisDurumLogEkle/Guncelle` durum doğrulaması aldı.

- [x] Adım 11: Yeni tabloların FK sütunlarına index ekle.
  - En az: `Odeme(SiparisID)`, `StokHareket(IcerikID)`, `StokHareket(SiparisID)`, `SiparisDurumLog(SiparisID)`, `UrunIcerik(IcerikID)`, `Siparis(CalisanID)`.
  - Index'ler `sys.indexes` kontrolüyle idempotent oluşturulacak; mevcut `IX_*` index'leri korunacak.
  - Index oluşturma scripti çalıştırma sırasında ilgili tablolar oluştuktan sonra çalışacak şekilde yerleştirilecek.
  - Yapılan: `05_yeni_tablolar.sql` sonuna `IX_Odeme_SiparisID`, `IX_StokHareket_IcerikID`, `IX_StokHareket_SiparisID`, `IX_SiparisDurumLog_SiparisID`, `IX_UrunIcerik_IcerikID`, `IX_Siparis_CalisanID` index'leri idempotent olarak eklendi. `03_trigger_index.sql` içindeki temel index'ler korundu. (`UQ_UrunIcerik` zaten `(UrunID, IcerikID)` üzerinde tekil index sağlıyor.)

## Aşama 4 — Ders Gereksinimleri, Dokümantasyon ve İsteğe Bağlı İşler

- [x] Adım 12: Hocanın gereksinimlerine göre kapsam kontrolü yap ve eksikleri tamamla.
  - Gereksinim matrisi çıkarılacak (tablo × CRUD, tablo × trigger, tablo × index).
  - **Her tablo için CRUD procedure:** 11 tablonun tamamı için Ekle/Listele/Güncelle/Sil prosedürleri kontrol edilecek; eksik olanlar mevcut adlandırma bozulmadan eklenecek.
  - **3 tabloda INSERT/UPDATE/DELETE trigger:** En az 3 farklı tabloda üç işlem türünü de kapsayan trigger'lar sağlanacak (ör. `SiparisDetay`, `Siparis` ve uygun üçüncü tablo; mevcut trigger'lar korunarak eksikler tamamlanacak).
  - **1 tabloda INSTEAD OF DELETE trigger:** Uygun bir tablo seçilip (ör. FK'lı silme davranışı yönetilecek şekilde) eklenecek ve test edilecek.
  - **3 tabloda PK dışı index:** En az 3 farklı tabloda PK dışı index bulunduğu doğrulanacak; eksikse tamamlanacak.
  - Sonuçlar README'ye gereksinim–karşılık tablosu olarak eklenecek.
  - Yapılan: Gereksinim matrisi aşağıdaki "Ders Gereksinimleri Kontrol Tablosu" bölümünde yer alıyor. Eksik olan `sp_SiparisGuncelle` 06'ya eklendi; böylece 11 tablonun tamamında CRUD prosedürleri bulunuyor. `09_trigger_gelistirmeleri.sql` oluşturuldu: `trg_Urun_SilmeKoruma` (INSTEAD OF DELETE), `trg_Siparis_SilmeKontrol` (AFTER DELETE), `trg_Calisan_Ekle/Guncelle/Sil`. Trigger kapsamı `SiparisDetay`, `Siparis` ve `Calisan` tablolarında INSERT/UPDATE/DELETE işlemlerini karşılıyor. PK dışı index'ler `Siparis`, `SiparisDetay`, `Urun` (03) ile `Odeme`, `StokHareket`, `SiparisDurumLog`, `UrunIcerik` (05) üzerinde mevcut.

- [x] Adım 13: README'yi proje dokümantasyonu olarak tamamla.
  - Çalıştırma sırası ve her script'in görevi.
  - Veritabanı/ER diyagramı (`diyagram.png` referansı ve gerekirse güncel diyagram).
  - Tablo, procedure, trigger, view ve index listeleri.
  - Örnek test senaryoları ve sonuçları.
  - Ekran görüntüleri bölümü (SSMS çıktıları/test sonuçları için ayrı bir klasör ve görsel bağlantılar).
  - Yapılan: Aşağıdaki bölümler eklendi: "Ders Gereksinimleri Kontrol Tablosu", "Veritabanı Şeması ve Diyagram", "Tablo / Procedure / Trigger / View / Index Listeleri", "Örnek Test Senaryoları", "Ekran Görüntüleri" ve en sonda "SSMS'te çalıştırma sırası". Uygulama sonrası stok, adet güncelleme ve fiyat sabitliği testleri çalıştırıldı; sonuçlar "Örnek Test Senaryoları" bölümünde kaydedildi.

- [ ] Adım 14 (İsteğe bağlı — bu çalışmada atlandı): `Urun.Icerik` sütununu yeniden adlandır.
  - `Urun.Icerik` sütunu, `Icerik` tablosuyla karışmaması için anlamlı bir adla (`Aciklama` veya `TarifAciklama` gibi) yeniden adlandırılacak.
  - Bu değişiklik tüm procedure, view ve ilgili sorgularda güncellenecek; tablo ve procedure adları değiştirilmeyecek.
  - Yalnızca diğer tüm adımlar tamamlandıktan sonra ve ayrı onayla yapılacak.
  - Yapılan: Kullanıcı talimatıyla yapılmadı; `Urun.Icerik` sütun adı korundu.

---

## Tamamlama Formatı

Bir adım bittiğinde ilgili satır `- [x]` yapılacak ve altına şu formatta kısa not eklenecek:

```markdown
- [x] Adım N: ...
  - Yapılan: Kısa açıklama (değişen dosyalar ve doğrulama sonucu).
```

---

## Ders Gereksinimleri Kontrol Tablosu

### 1) Her tablo için CRUD procedure (11/11 tablo)

| Tablo | Ekle | Listele | Güncelle | Sil |
|---|---|---|---|---|
| `Kategori` | `sp_KategoriEkle` | `sp_KategoriListele` | `sp_KategoriGuncelle` | `sp_KategoriSil` |
| `Urun` | `sp_UrunEkle` | `sp_UrunListele` | `sp_UrunGuncelle` | `sp_UrunSil` |
| `Musteri` | `sp_MusteriEkle` | `sp_MusteriListele` | `sp_MusteriGuncelle` | `sp_MusteriSil` |
| `Siparis` | `sp_SiparisEkle` | `sp_SiparisListele` | `sp_SiparisGuncelle`, `sp_SiparisDurumGuncelle` | `sp_SiparisSil` |
| `SiparisDetay` | `sp_SiparisDetayEkle` | `sp_SiparisDetayListele` | `sp_SiparisDetayGuncelle` | `sp_SiparisDetaySil` |
| `Icerik` | `sp_IcerikEkle` | `sp_IcerikListele` | `sp_IcerikGuncelle` | `sp_IcerikSil` |
| `UrunIcerik` | `sp_UrunIcerikEkle` | `sp_UrunIcerikListele` | `sp_UrunIcerikGuncelle` | `sp_UrunIcerikSil` |
| `Calisan` | `sp_CalisanEkle` | `sp_CalisanListele` | `sp_CalisanGuncelle` | `sp_CalisanSil` |
| `Odeme` | `sp_OdemeEkle` | `sp_OdemeListele` | `sp_OdemeGuncelle` | `sp_OdemeSil` |
| `StokHareket` | `sp_StokHareketEkle` | `sp_StokHareketListele` | `sp_StokHareketGuncelle` | `sp_StokHareketSil` |
| `SiparisDurumLog` | `sp_SiparisDurumLogEkle` | `sp_SiparisDurumLogListele` | `sp_SiparisDurumLogGuncelle` | `sp_SiparisDurumLogSil` |

> Not: `sp_OdemeSil` ve `sp_StokHareketSil` gibi silme prosedürleri iş kurallarına göre koruma içerir; örneğin sipariş kaynaklı stok hareketleri silinemez.

### 2) 3 tabloda INSERT / UPDATE / DELETE trigger

| Tablo | INSERT | UPDATE | DELETE |
|---|---|---|---|
| `SiparisDetay` | `trg_SiparisDetay_StokDus` (06) | `trg_SiparisDetay_StokGuncelle` (06) | `trg_SiparisDetay_StokIade` (06) |
| `Siparis` | `trg_Siparis_DurumLog` (06) | `trg_Siparis_DurumLog` (06) | `trg_Siparis_SilmeKontrol` (09) |
| `Calisan` | `trg_Calisan_Ekle` (09) | `trg_Calisan_Guncelle` (09) | `trg_Calisan_Sil` (09) |

### 3) 1 tabloda INSTEAD OF DELETE trigger

| Tablo | Trigger | Dosya | Davranış |
|---|---|---|---|
| `Urun` | `trg_Urun_SilmeKoruma` | `09_trigger_gelistirmeleri.sql` | Sipariş veya tarifte kullanılan ürünün silinmesini engeller; kullanılmayan ürünü siler |

### 4) 3+ tabloda PK dışı index

| Tablo | PK dışı index'ler | Dosya |
|---|---|---|
| `Siparis` | `IX_Siparis_MusteriID`, `IX_Siparis_CalisanID` | 03, 05 |
| `SiparisDetay` | `IX_SiparisDetay_SiparisID`, `IX_SiparisDetay_UrunID` | 03 |
| `Urun` | `IX_Urun_KategoriID` | 03 |
| `Odeme` | `IX_Odeme_SiparisID` | 05 |
| `StokHareket` | `IX_StokHareket_IcerikID`, `IX_StokHareket_SiparisID` | 05 |
| `SiparisDurumLog` | `IX_SiparisDurumLog_SiparisID` | 05 |
| `UrunIcerik` | `IX_UrunIcerik_IcerikID` (+ `UQ_UrunIcerik` tekil kısıt index'i) | 05 |

---

## Veritabanı Şeması ve Diyagram

![CampusCafe ER Diyagramı](diyagram.png)

- Şema 11 tablodan oluşur: `Kategori`, `Urun`, `Musteri`, `Siparis`, `SiparisDetay`, `Icerik`, `UrunIcerik`, `Calisan`, `Odeme`, `StokHareket`, `SiparisDurumLog`.
- `diyagram.png` son tablo yapısını gösterir. Diyagramda `Siparis` kutusunun kaydırma çubuğu nedeniyle `CalisanID` sütunu görünmeyebilir; `Calisan → Siparis` ilişkisi mevcuttur. Güncel diyagram görseli SSMS'te doğrulandıktan sonra bu bölümdeki dosyayla değiştirilebilir.
- `SiparisDetay.BirimFiyat` sipariş anındaki fiyatı saklar; ürün fiyatı sonradan değişse de geçmiş tutarlar değişmez.
- `StokHareket.Kaynak` sütunu hareketin `Manuel` mi yoksa siparişten mi (`Sipariş`) oluştuğunu ayırır.
- İzin verilen durumlar: `Alındı`, `Hazırlanıyor`, `Hazır`, `Teslim Edildi`, `İptal`.
- İzin verilen ödeme tipleri: `Nakit`, `Kart`, `QR`, `Ticket`.
- Stok hareketi tipleri: `Giriş`, `Çıkış`.

---

## Tablo / Procedure / Trigger / View / Index Listeleri

### Tablolar (11)
- Temel (00_sema): `Kategori`, `Urun`, `Musteri`, `Siparis`, `SiparisDetay`
- Yeni (05_yeni_tablolar): `Icerik`, `UrunIcerik`, `Calisan`, `Odeme`, `StokHareket`, `SiparisDurumLog`
- Sonradan eklenen sütunlar: `Siparis.CalisanID` (05), `SiparisDetay.BirimFiyat` (00_sema/geçiş), `StokHareket.Kaynak` (05/08)

### Procedure'ler
- Ürün/Kategori (01, 02_urun): `sp_UrunEkle`, `sp_UrunListele`, `sp_UrunGuncelle`, `sp_UrunSil`, `sp_KategoriEkle`, `sp_KategoriListele`, `sp_KategoriGuncelle`, `sp_KategoriSil`
- Müşteri/Sipariş (02_musteri, 06): `sp_MusteriEkle`, `sp_MusteriListele`, `sp_MusteriGuncelle`, `sp_MusteriSil`, `sp_SiparisEkle`, `sp_SiparisGuncelle`, `sp_SiparisDurumGuncelle`, `sp_SiparisListele`, `sp_SiparisSil`, `sp_SiparisDetayEkle`, `sp_SiparisDetayListele`, `sp_SiparisDetayGuncelle`, `sp_SiparisDetaySil`
- Özel sorgular (04): `sp_EnPahaliUrun`, `sp_EnCokUrunAlanMusteri`
- Yeni tablolar + stok + log (07): `sp_IcerikEkle/Listele/Guncelle/Sil`, `sp_UrunIcerikEkle/Listele/Guncelle/Sil`, `sp_CalisanEkle/Listele/Guncelle/Sil`, `sp_OdemeEkle/Listele/Guncelle/Sil`, `sp_StokHareketEkle/Listele/Guncelle/Sil`, `sp_SiparisDurumLogEkle/Listele/Guncelle/Sil`

### Trigger'lar
- `trg_SiparisDetay_StokDus` — 06 — INSERT: ürün + malzeme stoğu düşer, `StokHareket` (`Çıkış`, `Sipariş`) yazılır, negatif stokta rollback.
- `trg_SiparisDetay_StokGuncelle` — 06 — UPDATE: adet/ürün değişiminde eski iade + yeni düşüm, `StokHareket` yazılır, negatif stokta rollback.
- `trg_SiparisDetay_StokIade` — 06 — DELETE: stok iadesi, `StokHareket` (`Giriş`, `Sipariş`) yazılır.
- `trg_Siparis_DurumLog` — 06 — INSERT/UPDATE: sipariş durumu değişimini `SiparisDurumLog`'a yazar.
- `trg_Urun_SilmeKoruma` — 09 — INSTEAD OF DELETE: bağımlı ürün silmeyi engeller.
- `trg_Siparis_SilmeKontrol` — 09 — AFTER DELETE: bağlı kayıtlar varken doğrudan sipariş silmeyi engeller.
- `trg_Calisan_Ekle`, `trg_Calisan_Guncelle`, `trg_Calisan_Sil` — 09 — Çalışan doğrulama ve silme koruması.

### View'ler (07)
- `vw_SiparisOzet` — müşteri, çalışan, sipariş toplamı (`BirimFiyat` üzerinden) ve ödenen tutar özeti
- `vw_UrunStokDurumu` — ürün stok durumu (`Tükendi`/`Az`/`Yeterli`)
- `vw_UrunIcerikDetay` — ürün–malzeme tarif detayı

### Index'ler
- 03: `IX_Siparis_MusteriID`, `IX_SiparisDetay_SiparisID`, `IX_SiparisDetay_UrunID`, `IX_Urun_KategoriID`
- 05: `IX_Odeme_SiparisID`, `IX_StokHareket_IcerikID`, `IX_StokHareket_SiparisID`, `IX_SiparisDurumLog_SiparisID`, `IX_UrunIcerik_IcerikID`, `IX_Siparis_CalisanID`

---

## Örnek Test Senaryoları

> Uygulama sonrası 3, 4 ve 6 numaralı senaryolar (stok düşümü, adet güncellemesi ve fiyat sabitliği) bir transaction içinde çalıştırılıp `ROLLBACK` ile geri alındı; tüm kontroller başarılı oldu (17/17). Aşağıdaki diğer senaryolar beklenen davranışı belgeler.

1. **Sıfırdan kurulum:** "SSMS'te çalıştırma sırası" tablosundaki 13 dosyayı sırayla çalıştırın; `SELECT name FROM sys.tables ORDER BY name;` ile 11 tablo görülmeli.
2. **Ürün listeleme/test:** `EXEC sp_UrunListele;` → 5 örnek ürün, doğru kategori adlarıyla dönmeli; `EXEC sp_EnPahaliUrun;` en pahalı ürünü getirmeli.
3. **Sipariş ve stok düşümü:** İlk ürün stoğunu ve `Icerik` stoğunu (`Süt`) not alın. `EXEC sp_SiparisEkle @MusteriID = 1;` sonrasında dönen `SiparisID` ile `EXEC sp_SiparisDetayEkle @SiparisID = <ID>, @UrunID = <LatteID>, @Adet = 2;` çalıştırın. Ürün stoğu 2 azalmalı, `Süt` stoğu 0.4 azalmalı, `StokHareket`'te `Kaynak = N'Sipariş'`, `Tip = N'Çıkış'` satırı oluşmalı.
4. **Sipariş detay güncelleme (stok farkı):** `EXEC sp_SiparisDetayGuncelle @DetayID = <DetayID>, @Adet = 3;` → ürün stoğu 1 daha azalmalı, `Süt` stoğu 0.2 daha azalmalı; `StokHareket`'te iade (`Giriş`) ve yeni düşüm (`Çıkış`) kayıtları görülmeli. Adet tekrar 2'ye çekilince stoklar geri gelmeli.
5. **Yetersiz stok:** Çok yüksek adetle `sp_SiparisDetayEkle` veya `sp_SiparisDetayGuncelle` denendiğinde `THROW 50001` hatası alınmalı ve stoklar değişmemeli.
6. **BirimFiyat sabitliği:** Sipariş detayı eklendikten sonra `Urun.Fiyat` güncellenip `sp_SiparisListele`/`vw_SiparisOzet` çalıştırıldığında eski detayın `BirimFiyat` ve tutarı değişmemeli.
7. **StokHareket koruması:** `EXEC sp_StokHareketGuncelle @StokHareketID = <trigger kaydı>, @Miktar = 5;` ve `EXEC sp_StokHareketSil @StokHareketID = <trigger kaydı>;` → `THROW 50014` ile reddedilmeli. `sp_StokHareketEkle` ile eklenen manuel kayıt (`Kaynak = N'Manuel'`) düzenlenebilmeli/silinebilmeli. `EXEC sp_SiparisSil @SiparisID = <ID>;` sonrasında eski kayıt `SiparisID` `NULL` olsa bile `Kaynak = N'Sipariş'` olarak korunmalı ve yine düzenlenememeli/silinememeli.
8. **Ödeme doğrulama:** Kalan tutardan büyük `sp_OdemeEkle` → `THROW 50017`; geçersiz ödeme tipi → `THROW 50016`; 0/negatif tutar → `THROW 50015`; olmayan sipariş → `THROW 50011`. Geçerli `Kart` ödemesi eklenmeli.
9. **Durum doğrulama:** `sp_SiparisDurumGuncelle` ile `'Hazır'` yapılmalı ve `sp_SiparisDurumLogListele @SiparisID = <ID>;` yeni log satırı göstermeli; `'GeçersizDurum'` → `THROW 50019`.
10. **Silme korumaları:** Siparişte kullanılan ürün için `sp_UrunSil` → `THROW 50002`; tarifte kullanılan ürün için → `THROW 50009`; doğrudan `DELETE FROM Urun WHERE UrunID = <ID>;` → `trg_Urun_SilmeKoruma` engellemeli. Siparişli müşteri/çalışan silme engelli hata dönmeli.
11. **Tarif eksik kontrolü:** Ürün adlarından biri eksikken `06_stok_takip_trigger.sql` çalıştırılırsa `THROW 50013` ve eksik çift listesi alınmalı; tüm tarifler tamamsa tekrar çalıştırma hatasız geçmeli.
12. **Kısıt/trigger/index katalog kontrolü:** `SELECT name FROM sys.check_constraints ORDER BY name;`, `SELECT name, parent_name FROM sys.trigger_events` yerine `sys.triggers` + `sys.trigger_events`, ve PK dışı index'ler için `05_yeni_tablolar.sql` sonundaki örnek sorgular çalıştırılarak listeler doğrulanmalı.

### Uygulama ve Test Sonuçları (2026-12-16)

- **Yedek:** `C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\db_CampusCafe_FULL_20261216_204900.bak` (`RESTORE VERIFYONLY` başarılı).
- **Uygulanan dosyalar (README sırasıyla, `sqlcmd -I`):** `00_sema.sql`, `00_iliskiler.sql`, `00_ornek_veri.sql`, `01_urun_kategori_crud.sql`, `02_urun_procedure.sql`, `02_musteri_siparis_crud.sql`, `03_trigger_index.sql`, `04_ozel_sorgular.sql`, `05_yeni_tablolar.sql`, `08_sema_guncellemeleri.sql`, `06_stok_takip_trigger.sql`, `07_yeni_tablo_crud_view.sql`, `09_trigger_gelistirmeleri.sql` — tümü hatasız (exit 0).
- **Kısıt öncesi veri kontrolü:** `Siparis.Durum` değerleri `Alındı` (3), `Hazır` (1), `Hazırlanıyor` (4), `Teslim edildi` (1); `StokHareket.Tip` = `Çıkış`; `StokHareket.Kaynak` = `Sipariş`; `Odeme` boş. `Alındı` izin verilen durum listesine eklendi; mevcut veri değiştirilmedi.
- **Modül ayarı kontrolü:** `sys.sql_modules` içinde `uses_quoted_identifier = 0` olan 20 prosedür `-I` ile yeniden oluşturuldu; sonuçta 62 modülün tamamı `QUOTED_IDENTIFIER ON` ve `ANSI_NULLS ON`.
- **Stok testi (Latte, `Adet` 1→3):** Ürün stoğu 20 → 19 → 17; `Süt` 19.60 → 19.40 → 19.00; `Espresso` 96 → 94 → 90. `StokHareket` satırları `Kaynak = Sipariş` ile 2 (ekleme) + 4 (güncelleme: 2 `Giriş`, 2 `Çıkış`) = 6 kayıt oluştu.
- **Fiyat sabitliği testi:** `Latte.Fiyat` 90 → 140 güncellendiğinde mevcut `SiparisDetay.BirimFiyat` 90 ve sipariş tutarı 270 olarak değişmedi.
- **Geri alma:** `ROLLBACK` sonrası ürün/içerik stokları ve `Siparis` (9), `SiparisDetay` (8), `StokHareket` (2), `Odeme` (0), `SiparisDurumLog` (2) sayıları başlangıç değerlerine döndü.

---

## Ekran Görüntüleri

Uygulama ve testler tamamlandı; aşağıdaki görsellerin eklenmesi planlanmaktadır (henüz eklenmedi):

- `ekran_goruntuleri/01_tablolar.png` — 11 tablonun Object Explorer görünümü
- `ekran_goruntuleri/02_diyagram.png` — SSMS veritabanı diyagramı (güncel hali)
- `ekran_goruntuleri/03_trigger_procedure.png` — trigger/procedure listesi
- `ekran_goruntuleri/04_test_siparis_stok.png` — sipariş + stok hareket testi çıktısı
- `ekran_goruntuleri/05_test_kisitlar.png` — CHECK kısıtları ve hata mesajları

> Klasör henüz oluşturulmadı; görseller eklenince yukarıdaki bağlantılar güncellenecek.

---

## SSMS'te çalıştırma sırası

> Dosya numarası içerik grubunu belirtir; **çalıştırma sırası aşağıdaki tablodaki sıradır**. Özellikle `08_sema_guncellemeleri.sql`, `05_yeni_tablolar.sql`'den sonra ve `06_stok_takip_trigger.sql`'den önce çalıştırılmalıdır. Her dosyayı SSMS'te açıp `F5` ile sırayla çalıştırın; mevcut veritabanında önce yedek almanız önerilir. Mevcut veride yeni CHECK kısıtlarına uymayan kayıt varsa ilgili `08`/`05` script'i kısıt eklerken hata verir (veriyi sessizce değiştirmez). `sqlcmd` kullanılıyorsa `-I` (`QUOTED_IDENTIFIER ON`) parametresi verilmelidir; `06`, `07` ve `09` dosyaları ayrıca başlarında `SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;` içerir.
>
> **Uygulama durumu (2026-12-16):** Tablodaki 13 dosyanın tamamı yedek sonrası `db_CampusCafe` üzerinde sırayla ve hatasız çalıştırıldı.

| Sıra | Dosya | Görevi | Durum |
|---:|---|---|---|
| 1 | `00_sema.sql` | Veritabanı + 5 temel tablo; `SiparisDetay.BirimFiyat` geçişi ve eski fiyatların `Urun.Fiyat` ile doldurulması | **Yeni** |
| 2 | `00_iliskiler.sql` | Temel FK'lar + eksik `FK_Urun_Kategori` (idempotent) | **Değiştirildi** |
| 3 | `00_ornek_veri.sql` | Örnek kategori, 5 tarif ürünü ve müşteri verisi | **Yeni** |
| 4 | `01_urun_kategori_crud.sql` | Ürün güncelle/sil (korumalı) + Kategori CRUD; `sp_UrunSil` için `UrunIcerik` kontrolü | **Değiştirildi** |
| 5 | `02_urun_procedure.sql` | `sp_UrunListele`, `sp_UrunEkle` (çift tanımlar ve sözdizimi hatası temizlendi) | **Değiştirildi** |
| 6 | `02_musteri_siparis_crud.sql` | Müşteri CRUD, sipariş detay CRUD (`BirimFiyat`), sipariş listele/durum güncelle; eski `sp_SiparisEkle/Sil` kopyaları kaldırıldı | **Değiştirildi** (dosya adı `02_musteri_siparis_crud.sql` olarak düzeltildi) |
| 7 | `03_trigger_index.sql` | Temel tabloların PK dışı index'leri (trigger tanımları çıkarıldı) | **Değiştirildi** |
| 8 | `04_ozel_sorgular.sql` | En pahalı ürün ve en çok ürün alan müşteri prosedürleri | **Değişmedi** |
| 9 | `05_yeni_tablolar.sql` | 6 yeni tablo, `CalisanID`, CHECK kısıtları, `Kaynak` sütunu ve FK index'leri | **Değiştirildi** |
| 10 | `08_sema_guncellemeleri.sql` | Mevcut veritabanı için `Kaynak` sütunu/backfill ve tüm CHECK kısıtlarının idempotent eklenmesi | **Yeni** |
| 11 | `06_stok_takip_trigger.sql` | Malzeme+tarif verisi (eksikte `THROW 50013`), stok INSERT/UPDATE/DELETE trigger'ları, durum log trigger'ı, `sp_SiparisEkle/Guncelle/Sil` | **Değiştirildi** |
| 12 | `07_yeni_tablo_crud_view.sql` | Yeni tablo CRUD'ları, stok hareketi/ödeme/durum log doğrulamaları, `Kaynak` koruması ve 3 view | **Değiştirildi** |
| 13 | `09_trigger_gelistirmeleri.sql` | `Urun` INSTEAD OF DELETE, `Siparis` silme koruması, `Calisan` INSERT/UPDATE/DELETE trigger'ları | **Yeni** |

### Dosya durumu özeti

- **Yeni oluşturulanlar:** `00_sema.sql`, `00_ornek_veri.sql`, `08_sema_guncellemeleri.sql`, `09_trigger_gelistirmeleri.sql`
- **Değiştirilenler:** `00_iliskiler.sql`, `01_urun_kategori_crud.sql`, `02_urun_procedure.sql`, `02_musteri_siparis_crud.sql` (eski `02_müşteri_siparis_crud.sql` dosyasının yeniden adlandırılmış hali), `03_trigger_index.sql`, `05_yeni_tablolar.sql`, `06_stok_takip_trigger.sql`, `07_yeni_tablo_crud_view.sql`, `README.md`
- **Silinen:** `01_urun_kategori_crud (1).sql` (birebir kopya)
- **Değişmeyen:** `04_ozel_sorgular.sql`, `diyagram.png`
- **Atlanan:** Adım 14 (`Urun.Icerik` sütun adı değişikliği)
