USE db_CampusCafe;
GO

/* ============================================================
   SEMA GUNCELLEMELERI (MEVCUT VERITABANLARI ICIN GECIS SCRIPTI)
   Calistirma sirasi: 05_yeni_tablolar.sql'den SONRA,
                      06_stok_takip_trigger.sql'den ONCE.
   - Bu script idempotenttir; tekrar calistirmak zarar vermez.
   - Mevcut veriyi silmez/degistirmez; yalnizca eksik sutun,
     varsayilan ve CHECK kisitlarini ekler.
   ============================================================ */

/* ---------- 1) StokHareket.Kaynak sütunu (eski kurulumlar için) ---------- */
IF COL_LENGTH(N'dbo.StokHareket', N'Kaynak') IS NULL
    ALTER TABLE dbo.StokHareket
    ADD Kaynak NVARCHAR(20) NOT NULL
        CONSTRAINT DF_StokHareket_Kaynak DEFAULT (N'Manuel');
GO

/* Eski sipariş kaynaklı hareketler 'Sipariş' olarak işaretlenir */
UPDATE dbo.StokHareket
SET Kaynak = N'Sipariş'
WHERE SiparisID IS NOT NULL
  AND Kaynak <> N'Sipariş';
GO

IF NOT EXISTS (SELECT 1
               FROM sys.default_constraints dc
               JOIN sys.columns c
                 ON c.object_id = dc.parent_object_id
                AND c.column_id = dc.parent_column_id
               WHERE dc.parent_object_id = OBJECT_ID(N'dbo.StokHareket')
                 AND c.name = N'Kaynak')
    ALTER TABLE dbo.StokHareket
    ADD CONSTRAINT DF_StokHareket_Kaynak DEFAULT (N'Manuel') FOR Kaynak;
GO

/* ---------- 2) CHECK KISITLARI ---------- */

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Kategori_Ad' AND parent_object_id = OBJECT_ID(N'dbo.Kategori'))
    ALTER TABLE dbo.Kategori
    ADD CONSTRAINT CK_Kategori_Ad CHECK (LEN(LTRIM(RTRIM(Ad))) > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Urun_Ad' AND parent_object_id = OBJECT_ID(N'dbo.Urun'))
    ALTER TABLE dbo.Urun
    ADD CONSTRAINT CK_Urun_Ad CHECK (LEN(LTRIM(RTRIM(Ad))) > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Urun_Fiyat' AND parent_object_id = OBJECT_ID(N'dbo.Urun'))
    ALTER TABLE dbo.Urun
    ADD CONSTRAINT CK_Urun_Fiyat CHECK (Fiyat >= 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Musteri_AdSoyad' AND parent_object_id = OBJECT_ID(N'dbo.Musteri'))
    ALTER TABLE dbo.Musteri
    ADD CONSTRAINT CK_Musteri_AdSoyad CHECK (LEN(LTRIM(RTRIM(AdSoyad))) > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Siparis_Durum' AND parent_object_id = OBJECT_ID(N'dbo.Siparis'))
    ALTER TABLE dbo.Siparis
    ADD CONSTRAINT CK_Siparis_Durum
        CHECK (Durum IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal'));

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_SiparisDetay_Adet' AND parent_object_id = OBJECT_ID(N'dbo.SiparisDetay'))
    ALTER TABLE dbo.SiparisDetay
    ADD CONSTRAINT CK_SiparisDetay_Adet CHECK (Adet > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_SiparisDetay_BirimFiyat' AND parent_object_id = OBJECT_ID(N'dbo.SiparisDetay'))
    ALTER TABLE dbo.SiparisDetay
    ADD CONSTRAINT CK_SiparisDetay_BirimFiyat CHECK (BirimFiyat >= 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Icerik_Ad' AND parent_object_id = OBJECT_ID(N'dbo.Icerik'))
    ALTER TABLE dbo.Icerik
    ADD CONSTRAINT CK_Icerik_Ad CHECK (LEN(LTRIM(RTRIM(Ad))) > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Icerik_Birim' AND parent_object_id = OBJECT_ID(N'dbo.Icerik'))
    ALTER TABLE dbo.Icerik
    ADD CONSTRAINT CK_Icerik_Birim CHECK (LEN(LTRIM(RTRIM(Birim))) > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_UrunIcerik_Miktar' AND parent_object_id = OBJECT_ID(N'dbo.UrunIcerik'))
    ALTER TABLE dbo.UrunIcerik
    ADD CONSTRAINT CK_UrunIcerik_Miktar CHECK (Miktar > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Calisan_AdSoyad' AND parent_object_id = OBJECT_ID(N'dbo.Calisan'))
    ALTER TABLE dbo.Calisan
    ADD CONSTRAINT CK_Calisan_AdSoyad CHECK (LEN(LTRIM(RTRIM(AdSoyad))) > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Odeme_Tutar' AND parent_object_id = OBJECT_ID(N'dbo.Odeme'))
    ALTER TABLE dbo.Odeme
    ADD CONSTRAINT CK_Odeme_Tutar CHECK (Tutar > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_Odeme_OdemeTipi' AND parent_object_id = OBJECT_ID(N'dbo.Odeme'))
    ALTER TABLE dbo.Odeme
    ADD CONSTRAINT CK_Odeme_OdemeTipi
        CHECK (OdemeTipi IN (N'Nakit', N'Kart', N'QR', N'Ticket'));

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_StokHareket_Miktar' AND parent_object_id = OBJECT_ID(N'dbo.StokHareket'))
    ALTER TABLE dbo.StokHareket
    ADD CONSTRAINT CK_StokHareket_Miktar CHECK (Miktar > 0);

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_StokHareket_Tip' AND parent_object_id = OBJECT_ID(N'dbo.StokHareket'))
    ALTER TABLE dbo.StokHareket
    ADD CONSTRAINT CK_StokHareket_Tip CHECK (Tip IN (N'Giriş', N'Çıkış'));

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_StokHareket_Kaynak' AND parent_object_id = OBJECT_ID(N'dbo.StokHareket'))
    ALTER TABLE dbo.StokHareket
    ADD CONSTRAINT CK_StokHareket_Kaynak CHECK (Kaynak IN (N'Manuel', N'Sipariş'));

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_SiparisDurumLog_YeniDurum' AND parent_object_id = OBJECT_ID(N'dbo.SiparisDurumLog'))
    ALTER TABLE dbo.SiparisDurumLog
    ADD CONSTRAINT CK_SiparisDurumLog_YeniDurum
        CHECK (YeniDurum IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal'));

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE name = N'CK_SiparisDurumLog_EskiDurum' AND parent_object_id = OBJECT_ID(N'dbo.SiparisDurumLog'))
    ALTER TABLE dbo.SiparisDurumLog
    ADD CONSTRAINT CK_SiparisDurumLog_EskiDurum
        CHECK (EskiDurum IS NULL OR EskiDurum IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal'));
GO
