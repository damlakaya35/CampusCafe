SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

USE db_CampusCafe;
GO

/* ============================================================
   1) ÖRNEK İÇERİK VERİSİ (Icerik boşsa eklenir)
   ============================================================ */
IF NOT EXISTS (SELECT 1 FROM Icerik)
BEGIN
    INSERT INTO Icerik (Ad, StokMiktari, Birim) VALUES
    (N'Süt', 20, N'litre'),
    (N'Espresso', 100, N'shot'),
    (N'Su', 50, N'litre'),
    (N'Çikolata', 2000, N'gram'),
    (N'Un', 5000, N'gram'),
    (N'Yumurta', 60, N'adet'),
    (N'Krem peynir', 3000, N'gram'),
    (N'Bisküvi', 2000, N'gram'),
    (N'Fındık', 1000, N'gram'),
    (N'Limon', 40, N'adet'),
    (N'Şeker', 5000, N'gram');
END
GO

-- Ürünlerin içerikleri (ürün adı ve içerik adına göre eşleşir)
DECLARE @BeklenenTarif TABLE (
    UrunAd   NVARCHAR(100) NOT NULL,
    IcerikAd NVARCHAR(100) NOT NULL,
    Miktar   DECIMAL(10,2) NOT NULL
);

INSERT INTO @BeklenenTarif (UrunAd, IcerikAd, Miktar) VALUES
    (N'Latte', N'Süt', 0.2), (N'Latte', N'Espresso', 2),
    (N'Americano', N'Espresso', 2), (N'Americano', N'Su', 0.2),
    (N'Cheesecake', N'Krem peynir', 150), (N'Cheesecake', N'Yumurta', 1),
    (N'Cheesecake', N'Un', 30), (N'Cheesecake', N'Bisküvi', 40),
    (N'Brownie', N'Çikolata', 80), (N'Brownie', N'Un', 40),
    (N'Brownie', N'Yumurta', 1), (N'Brownie', N'Fındık', 20),
    (N'Limonata', N'Limon', 2), (N'Limonata', N'Su', 0.3),
    (N'Limonata', N'Şeker', 20);

INSERT INTO UrunIcerik (UrunID, IcerikID, Miktar)
SELECT u.UrunID, i.IcerikID, b.Miktar
FROM @BeklenenTarif b
JOIN Urun u   ON u.Ad = b.UrunAd
JOIN Icerik i ON i.Ad = b.IcerikAd
WHERE NOT EXISTS (SELECT 1 FROM UrunIcerik x
                  WHERE x.UrunID = u.UrunID AND x.IcerikID = i.IcerikID);

-- Eksik ürün veya içerik nedeniyle eklenemeyen tarif varsa sessizce geçme.
-- (Tüm tarifler zaten varsa @Eksik NULL kalır; script tekrar çalıştırılabilir.)
DECLARE @EksikTarifler NVARCHAR(MAX) = NULL;
SELECT @EksikTarifler = STUFF((
    SELECT N', ' + b.UrunAd + N' -> ' + b.IcerikAd
    FROM @BeklenenTarif b
    WHERE NOT EXISTS (
        SELECT 1
        FROM UrunIcerik x
        JOIN Urun u   ON u.UrunID = x.UrunID
        JOIN Icerik i ON i.IcerikID = x.IcerikID
        WHERE u.Ad = b.UrunAd AND i.Ad = b.IcerikAd)
    ORDER BY b.UrunAd, b.IcerikAd
    FOR XML PATH(''), TYPE
).value('.', 'NVARCHAR(MAX)'), 1, 2, N'');

IF @EksikTarifler IS NOT NULL
BEGIN
    DECLARE @TarifHataMesaji NVARCHAR(2048) =
        N'Tarif eklenemedi; eksik ürün veya içerik eşleşmesi: ' + @EksikTarifler;
    THROW 50013, @TarifHataMesaji, 1;
END
GO

/* ============================================================
   2) TRIGGER: sipariş detayı eklenince ürün ve içerik stoğu düşer,
      StokHareket'e kayıt yazılır
   ============================================================ */
CREATE OR ALTER TRIGGER trg_SiparisDetay_StokDus
ON SiparisDetay
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Ürün stoğu
    UPDATE u
    SET u.Stok = u.Stok - x.Toplam
    FROM Urun u
    JOIN (SELECT UrunID, SUM(Adet) AS Toplam
          FROM inserted GROUP BY UrunID) x ON x.UrunID = u.UrunID;

    -- İçerik stoğu
    UPDATE ic
    SET ic.StokMiktari = ic.StokMiktari - x.Toplam
    FROM Icerik ic
    JOIN (SELECT ui.IcerikID, SUM(ui.Miktar * ins.Adet) AS Toplam
          FROM inserted ins
          JOIN UrunIcerik ui ON ui.UrunID = ins.UrunID
          GROUP BY ui.IcerikID) x ON x.IcerikID = ic.IcerikID;

    -- Stok hareketi kaydı (çıkış)
    INSERT INTO StokHareket (IcerikID, SiparisID, Miktar, Tip, Kaynak)
    SELECT ui.IcerikID, ins.SiparisID, SUM(ui.Miktar * ins.Adet), N'Çıkış', N'Sipariş'
    FROM inserted ins
    JOIN UrunIcerik ui ON ui.UrunID = ins.UrunID
    GROUP BY ui.IcerikID, ins.SiparisID;

    -- Stok yetmediyse her şeyi geri al
    IF EXISTS (SELECT 1 FROM Urun u JOIN inserted i ON i.UrunID = u.UrunID
               WHERE u.Stok < 0)
       OR EXISTS (SELECT 1 FROM Icerik ic
                  WHERE ic.StokMiktari < 0
                    AND ic.IcerikID IN (SELECT ui.IcerikID
                                        FROM inserted ins
                                        JOIN UrunIcerik ui ON ui.UrunID = ins.UrunID))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, N'Yetersiz stok, sipariş detayı eklenemedi.', 1;
    END
END
GO

/* ============================================================
   3) TRIGGER: sipariş detayı silinince stoklar geri gelir
   ============================================================ */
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
          FROM deleted GROUP BY UrunID) x ON x.UrunID = u.UrunID;

    UPDATE ic
    SET ic.StokMiktari = ic.StokMiktari + x.Toplam
    FROM Icerik ic
    JOIN (SELECT ui.IcerikID, SUM(ui.Miktar * d.Adet) AS Toplam
          FROM deleted d
          JOIN UrunIcerik ui ON ui.UrunID = d.UrunID
          GROUP BY ui.IcerikID) x ON x.IcerikID = ic.IcerikID;

    INSERT INTO StokHareket (IcerikID, SiparisID, Miktar, Tip, Kaynak)
    SELECT ui.IcerikID, d.SiparisID, SUM(ui.Miktar * d.Adet), N'Giriş', N'Sipariş'
    FROM deleted d
    JOIN UrunIcerik ui ON ui.UrunID = d.UrunID
    GROUP BY ui.IcerikID, d.SiparisID;
END
GO

/* ============================================================
   3b) TRIGGER: sipariş detayı güncellenince adet/ürün farkı stoğa yansır
       - Eski satır geri iade edilir, yeni satır yeniden düşülür.
       - Ürün stoğu, malzeme stoğu ve StokHareket birlikte güncellenir.
   ============================================================ */
CREATE OR ALTER TRIGGER trg_SiparisDetay_StokGuncelle
ON SiparisDetay
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Degisen TABLE (
        DetayID    INT PRIMARY KEY,
        SiparisID  INT NOT NULL,
        EskiUrunID INT NOT NULL,
        YeniUrunID INT NOT NULL,
        EskiAdet   INT NOT NULL,
        YeniAdet   INT NOT NULL
    );

    INSERT INTO @Degisen (DetayID, SiparisID, EskiUrunID, YeniUrunID, EskiAdet, YeniAdet)
    SELECT i.DetayID, i.SiparisID, d.UrunID, i.UrunID, d.Adet, i.Adet
    FROM inserted i
    JOIN deleted d ON d.DetayID = i.DetayID
    WHERE i.Adet <> d.Adet OR i.UrunID <> d.UrunID;

    IF NOT EXISTS (SELECT 1 FROM @Degisen)
        RETURN;

    -- Eski ürün stoğu iade
    UPDATE u
    SET u.Stok = u.Stok + x.Toplam
    FROM Urun u
    JOIN (SELECT EskiUrunID AS UrunID, SUM(EskiAdet) AS Toplam
          FROM @Degisen
          GROUP BY EskiUrunID) x ON x.UrunID = u.UrunID;

    -- Yeni ürün stoğu düş
    UPDATE u
    SET u.Stok = u.Stok - x.Toplam
    FROM Urun u
    JOIN (SELECT YeniUrunID AS UrunID, SUM(YeniAdet) AS Toplam
          FROM @Degisen
          GROUP BY YeniUrunID) x ON x.UrunID = u.UrunID;

    -- Eski ürünün malzeme stoğu iade
    UPDATE ic
    SET ic.StokMiktari = ic.StokMiktari + x.Toplam
    FROM Icerik ic
    JOIN (SELECT ui.IcerikID, SUM(ui.Miktar * d.EskiAdet) AS Toplam
          FROM @Degisen d
          JOIN UrunIcerik ui ON ui.UrunID = d.EskiUrunID
          GROUP BY ui.IcerikID) x ON x.IcerikID = ic.IcerikID;

    -- Yeni ürünün malzeme stoğu düş
    UPDATE ic
    SET ic.StokMiktari = ic.StokMiktari - x.Toplam
    FROM Icerik ic
    JOIN (SELECT ui.IcerikID, SUM(ui.Miktar * d.YeniAdet) AS Toplam
          FROM @Degisen d
          JOIN UrunIcerik ui ON ui.UrunID = d.YeniUrunID
          GROUP BY ui.IcerikID) x ON x.IcerikID = ic.IcerikID;

    -- Stok hareketi: eski miktar iade (Giriş), yeni miktar çıkış (Çıkış)
    INSERT INTO StokHareket (IcerikID, SiparisID, Miktar, Tip, Kaynak)
    SELECT ui.IcerikID, d.SiparisID, SUM(ui.Miktar * d.EskiAdet), N'Giriş', N'Sipariş'
    FROM @Degisen d
    JOIN UrunIcerik ui ON ui.UrunID = d.EskiUrunID
    GROUP BY ui.IcerikID, d.SiparisID;

    INSERT INTO StokHareket (IcerikID, SiparisID, Miktar, Tip, Kaynak)
    SELECT ui.IcerikID, d.SiparisID, SUM(ui.Miktar * d.YeniAdet), N'Çıkış', N'Sipariş'
    FROM @Degisen d
    JOIN UrunIcerik ui ON ui.UrunID = d.YeniUrunID
    GROUP BY ui.IcerikID, d.SiparisID;

    -- Stok eksiye düştüyse güncellemeyi geri al
    IF EXISTS (SELECT 1 FROM Urun u
               JOIN (SELECT DISTINCT YeniUrunID FROM @Degisen) y ON y.YeniUrunID = u.UrunID
               WHERE u.Stok < 0)
       OR EXISTS (SELECT 1 FROM Icerik ic
                  WHERE ic.StokMiktari < 0
                    AND ic.IcerikID IN (SELECT ui.IcerikID
                                        FROM @Degisen d
                                        JOIN UrunIcerik ui ON ui.UrunID = d.YeniUrunID))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, N'Yetersiz stok, sipariş detayı güncellenemedi.', 1;
    END
END
GO

/* ============================================================
   4) TRIGGER: sipariş eklenince / durumu değişince geçmişe yazılır
   ============================================================ */
CREATE OR ALTER TRIGGER trg_Siparis_DurumLog
ON Siparis
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO SiparisDurumLog (SiparisID, EskiDurum, YeniDurum)
    SELECT i.SiparisID, d.Durum, i.Durum
    FROM inserted i
    LEFT JOIN deleted d ON d.SiparisID = i.SiparisID
    WHERE i.Durum IS NOT NULL
      AND (d.SiparisID IS NULL OR ISNULL(d.Durum, N'') <> i.Durum);
END
GO

/* ============================================================
   5) PROCEDURE GÜNCELLEMELERİ
   ============================================================ */
-- Çalışan bilgisi de alır (isteğe bağlı)
CREATE OR ALTER PROCEDURE sp_SiparisEkle
    @MusteriID INT,
    @Durum NVARCHAR(50) = N'Hazırlanıyor',
    @CalisanID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Siparis (MusteriID, Tarih, Durum, CalisanID)
    VALUES (@MusteriID, GETDATE(), @Durum, @CalisanID);

    SELECT SCOPE_IDENTITY() AS SiparisID;
END
GO

-- Mevcut siparişin müşteri, durum ve çalışan bilgisini günceller
CREATE OR ALTER PROCEDURE sp_SiparisGuncelle
    @SiparisID INT,
    @MusteriID INT,
    @Durum NVARCHAR(50),
    @CalisanID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Siparis WHERE SiparisID = @SiparisID)
        THROW 50011, N'Sipariş bulunamadı.', 1;

    IF @Durum IS NULL
       OR @Durum NOT IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal')
        THROW 50019, N'Geçersiz sipariş durumu.', 1;

    UPDATE Siparis
    SET MusteriID = @MusteriID,
        Durum = @Durum,
        CalisanID = @CalisanID
    WHERE SiparisID = @SiparisID;
END
GO

-- Bağlı kayıtlar (ödeme, durum geçmişi, stok hareketi) ile birlikte siler
CREATE OR ALTER PROCEDURE sp_SiparisSil
    @SiparisID INT
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM SiparisDetay WHERE SiparisID = @SiparisID;   -- stok iade trigger'ı çalışır
        UPDATE StokHareket SET SiparisID = NULL WHERE SiparisID = @SiparisID;
        DELETE FROM SiparisDurumLog WHERE SiparisID = @SiparisID;
        DELETE FROM Odeme WHERE SiparisID = @SiparisID;
        DELETE FROM Siparis WHERE SiparisID = @SiparisID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO 