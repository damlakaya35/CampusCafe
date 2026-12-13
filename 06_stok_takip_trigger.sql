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
INSERT INTO UrunIcerik (UrunID, IcerikID, Miktar)
SELECT u.UrunID, i.IcerikID, v.Miktar
FROM (VALUES
    (N'Latte', N'Süt', 0.2), (N'Latte', N'Espresso', 2),
    (N'Americano', N'Espresso', 2), (N'Americano', N'Su', 0.2),
    (N'Cheesecake', N'Krem peynir', 150), (N'Cheesecake', N'Yumurta', 1),
    (N'Cheesecake', N'Un', 30), (N'Cheesecake', N'Bisküvi', 40),
    (N'Brownie', N'Çikolata', 80), (N'Brownie', N'Un', 40),
    (N'Brownie', N'Yumurta', 1), (N'Brownie', N'Fındık', 20),
    (N'Limonata', N'Limon', 2), (N'Limonata', N'Su', 0.3),
    (N'Limonata', N'Şeker', 20)
) v (UrunAd, IcerikAd, Miktar)
JOIN Urun u   ON u.Ad = v.UrunAd
JOIN Icerik i ON i.Ad = v.IcerikAd
WHERE NOT EXISTS (SELECT 1 FROM UrunIcerik x
                  WHERE x.UrunID = u.UrunID AND x.IcerikID = i.IcerikID);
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
    INSERT INTO StokHareket (IcerikID, SiparisID, Miktar, Tip)
    SELECT ui.IcerikID, ins.SiparisID, SUM(ui.Miktar * ins.Adet), N'Çıkış'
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

    INSERT INTO StokHareket (IcerikID, SiparisID, Miktar, Tip)
    SELECT ui.IcerikID, d.SiparisID, SUM(ui.Miktar * d.Adet), N'Giriş'
    FROM deleted d
    JOIN UrunIcerik ui ON ui.UrunID = d.UrunID
    GROUP BY ui.IcerikID, d.SiparisID;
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