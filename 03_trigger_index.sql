USE db_CampusCafe;
GO

/* ---------- TRIGGER 1: sipariş detayı eklenince stok düş ---------- */
CREATE OR ALTER TRIGGER trg_SiparisDetay_StokDus
ON SiparisDetay
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE u
    SET u.Stok = u.Stok - x.Toplam
    FROM Urun u
    JOIN (SELECT UrunID, SUM(Adet) AS Toplam
          FROM inserted
          GROUP BY UrunID) x ON x.UrunID = u.UrunID;

    -- Stok eksiye düştüyse işlemi geri al
    IF EXISTS (SELECT 1 FROM Urun u
               JOIN inserted i ON i.UrunID = u.UrunID
               WHERE u.Stok < 0)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, N'Yetersiz stok, sipariş detayı eklenemedi.', 1;
    END
END
GO

/* ---------- TRIGGER 2: sipariş detayı silinince stoğu geri ver ---------- */
CREATE OR ALTER TRIGGER trg_SiparisDetay_StokIade
ON SiparisDetay
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE u
    SET u.Stok = u.Stok + x.Toplam
    FROM Urun u
    JOIN (SELECT UrunID, SUM(Adet) AS Toplam
          FROM deleted
          GROUP BY UrunID) x ON x.UrunID = u.UrunID;
END
GO

/* ---------- INDEX ---------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Siparis_MusteriID')
    CREATE NONCLUSTERED INDEX IX_Siparis_MusteriID ON Siparis(MusteriID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_SiparisDetay_SiparisID')
    CREATE NONCLUSTERED INDEX IX_SiparisDetay_SiparisID ON SiparisDetay(SiparisID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_SiparisDetay_UrunID')
    CREATE NONCLUSTERED INDEX IX_SiparisDetay_UrunID ON SiparisDetay(UrunID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Urun_KategoriID')
    CREATE NONCLUSTERED INDEX IX_Urun_KategoriID ON Urun(KategoriID);
GO

/* ---------- TEST ---------- */
-- 1) Önce stoğa bak:
-- SELECT UrunID, Ad, Stok FROM Urun WHERE UrunID = 5;

-- 2) Sipariş aç ve detay ekle (SiparisID'yi kendi açtığınla değiştir):
-- EXEC sp_SiparisEkle @MusteriID = 1;
-- EXEC sp_SiparisDetayEkle @SiparisID = 1, @UrunID = 5, @Adet = 2;

-- 3) Stok 2 azalmış olmalı:
-- SELECT UrunID, Ad, Stok FROM Urun WHERE UrunID = 5;

-- 4) Yetersiz stok testi (hata vermeli, stok değişmemeli):
-- EXEC sp_SiparisDetayEkle @SiparisID = 1, @UrunID = 5, @Adet = 9999;

-- 5) Detayı sil, stok geri gelmeli:
-- EXEC sp_SiparisDetaySil @DetayID = 1;
-- SELECT UrunID, Ad, Stok FROM Urun WHERE UrunID = 5;
