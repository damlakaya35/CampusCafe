SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

USE db_CampusCafe;
GO

/* ============================================================
   EK TRIGGER'LAR (DERS GEREKSINIMLERI)
   Calistirma sirasi: en son (07_yeni_tablo_crud_view.sql sonrasi)

   Kapsam:
   - 3 tabloda INSERT / UPDATE / DELETE trigger'lari:
       1) SiparisDetay : trg_SiparisDetay_StokDus (INSERT, 06)
                         trg_SiparisDetay_StokGuncelle (UPDATE, 06)
                         trg_SiparisDetay_StokIade (DELETE, 06)
       2) Siparis      : trg_Siparis_DurumLog (INSERT, UPDATE - 06)
                         trg_Siparis_SilmeKontrol (DELETE - burada)
       3) Calisan      : trg_Calisan_Ekle (INSERT - burada)
                         trg_Calisan_Guncelle (UPDATE - burada)
                         trg_Calisan_Sil (DELETE - burada)
   - 1 tabloda INSTEAD OF DELETE trigger:
       Urun : trg_Urun_SilmeKoruma (burada)
   ============================================================ */

/* ============================================================
   1) INSTEAD OF DELETE: Urun
      Siparişlerde veya UrunIcerik'te kullanılan ürün silinemez.
   ============================================================ */
CREATE OR ALTER TRIGGER trg_Urun_SilmeKoruma
ON dbo.Urun
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        WHERE EXISTS (SELECT 1 FROM dbo.SiparisDetay sd WHERE sd.UrunID = d.UrunID)
           OR EXISTS (SELECT 1 FROM dbo.UrunIcerik ui WHERE ui.UrunID = d.UrunID)
    )
    BEGIN
        THROW 50023, N'Bu ürün siparişlerde veya tariflerde kullanıldığı için silinemez.', 1;
    END

    DELETE u
    FROM dbo.Urun u
    JOIN deleted d ON d.UrunID = u.UrunID;
END
GO

/* ============================================================
   2) Siparis AFTER DELETE: bağlı kayıtlar varken doğrudan
      sipariş silinmesini engeller. Tam silme için sp_SiparisSil
      kullanılmalıdır (bağlı kayıtları sırasıyla temizler).
   ============================================================ */
CREATE OR ALTER TRIGGER trg_Siparis_SilmeKontrol
ON dbo.Siparis
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.SiparisDetay d JOIN deleted x ON d.SiparisID = x.SiparisID)
       OR EXISTS (SELECT 1 FROM dbo.Odeme o JOIN deleted x ON o.SiparisID = x.SiparisID)
       OR EXISTS (SELECT 1 FROM dbo.SiparisDurumLog l JOIN deleted x ON l.SiparisID = x.SiparisID)
       OR EXISTS (SELECT 1 FROM dbo.StokHareket h JOIN deleted x ON h.SiparisID = x.SiparisID)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50020, N'Siparişe bağlı kayıtlar varken sipariş silinemez; sp_SiparisSil kullanın.', 1;
    END
END
GO

/* ============================================================
   3) Calisan INSERT / UPDATE / DELETE trigger'lari
   ============================================================ */
CREATE OR ALTER TRIGGER trg_Calisan_Ekle
ON dbo.Calisan
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted
               WHERE AdSoyad IS NULL OR LEN(LTRIM(RTRIM(AdSoyad))) = 0)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50021, N'Çalışan adı boş olamaz.', 1;
    END
END
GO

CREATE OR ALTER TRIGGER trg_Calisan_Guncelle
ON dbo.Calisan
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted
               WHERE AdSoyad IS NULL OR LEN(LTRIM(RTRIM(AdSoyad))) = 0)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50021, N'Çalışan adı boş olamaz.', 1;
    END
END
GO

CREATE OR ALTER TRIGGER trg_Calisan_Sil
ON dbo.Calisan
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Siparis s
               JOIN deleted d ON s.CalisanID = d.CalisanID)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50022, N'Çalışanın aldığı siparişler var, silinemez.', 1;
    END
END
GO
