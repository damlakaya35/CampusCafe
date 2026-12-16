SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

USE db_CampusCafe;
GO

/* ============================================================
   ICERIK
   ============================================================ */
CREATE OR ALTER PROCEDURE sp_IcerikEkle
    @Ad NVARCHAR(100), @StokMiktari DECIMAL(10,2), @Birim NVARCHAR(20)
AS
BEGIN
    INSERT INTO Icerik (Ad, StokMiktari, Birim) VALUES (@Ad, @StokMiktari, @Birim);
END
GO

CREATE OR ALTER PROCEDURE sp_IcerikListele
AS
BEGIN
    SELECT IcerikID, Ad, StokMiktari, Birim FROM Icerik;
END
GO

CREATE OR ALTER PROCEDURE sp_IcerikGuncelle
    @IcerikID INT, @Ad NVARCHAR(100), @StokMiktari DECIMAL(10,2), @Birim NVARCHAR(20)
AS
BEGIN
    UPDATE Icerik SET Ad = @Ad, StokMiktari = @StokMiktari, Birim = @Birim
    WHERE IcerikID = @IcerikID;
END
GO

CREATE OR ALTER PROCEDURE sp_IcerikSil
    @IcerikID INT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM UrunIcerik WHERE IcerikID = @IcerikID)
       OR EXISTS (SELECT 1 FROM StokHareket WHERE IcerikID = @IcerikID)
        THROW 50004, N'Bu içerik ürünlerde veya stok hareketlerinde kullanılıyor, silinemez.', 1;

    DELETE FROM Icerik WHERE IcerikID = @IcerikID;
END
GO

/* ============================================================
   URUN ICERIK
   ============================================================ */
CREATE OR ALTER PROCEDURE sp_UrunIcerikEkle
    @UrunID INT, @IcerikID INT, @Miktar DECIMAL(10,2)
AS
BEGIN
    INSERT INTO UrunIcerik (UrunID, IcerikID, Miktar) VALUES (@UrunID, @IcerikID, @Miktar);
END
GO

CREATE OR ALTER PROCEDURE sp_UrunIcerikListele
AS
BEGIN
    SELECT ui.UrunIcerikID, u.Ad AS Urun, i.Ad AS Icerik, ui.Miktar, i.Birim
    FROM UrunIcerik ui
    JOIN Urun u   ON u.UrunID = ui.UrunID
    JOIN Icerik i ON i.IcerikID = ui.IcerikID
    ORDER BY u.Ad, i.Ad;
END
GO

CREATE OR ALTER PROCEDURE sp_UrunIcerikGuncelle
    @UrunIcerikID INT, @Miktar DECIMAL(10,2)
AS
BEGIN
    UPDATE UrunIcerik SET Miktar = @Miktar WHERE UrunIcerikID = @UrunIcerikID;
END
GO

CREATE OR ALTER PROCEDURE sp_UrunIcerikSil
    @UrunIcerikID INT
AS
BEGIN
    DELETE FROM UrunIcerik WHERE UrunIcerikID = @UrunIcerikID;
END
GO

/* ============================================================
   CALISAN
   ============================================================ */
CREATE OR ALTER PROCEDURE sp_CalisanEkle
    @AdSoyad NVARCHAR(100), @Gorev NVARCHAR(50)
AS
BEGIN
    INSERT INTO Calisan (AdSoyad, Gorev) VALUES (@AdSoyad, @Gorev);
END
GO

CREATE OR ALTER PROCEDURE sp_CalisanListele
AS
BEGIN
    SELECT CalisanID, AdSoyad, Gorev FROM Calisan;
END
GO

CREATE OR ALTER PROCEDURE sp_CalisanGuncelle
    @CalisanID INT, @AdSoyad NVARCHAR(100), @Gorev NVARCHAR(50)
AS
BEGIN
    UPDATE Calisan SET AdSoyad = @AdSoyad, Gorev = @Gorev WHERE CalisanID = @CalisanID;
END
GO

CREATE OR ALTER PROCEDURE sp_CalisanSil
    @CalisanID INT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Siparis WHERE CalisanID = @CalisanID)
        THROW 50006, N'Çalışanın aldığı siparişler var, silinemez.', 1;

    DELETE FROM Calisan WHERE CalisanID = @CalisanID;
END
GO

/* ============================================================
   ODEME
   ============================================================ */
CREATE OR ALTER PROCEDURE sp_OdemeEkle
    @SiparisID INT, @Tutar DECIMAL(10,2), @OdemeTipi NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    IF @Tutar IS NULL OR @Tutar <= 0
        THROW 50015, N'Ödeme tutarı 0''dan büyük olmalıdır.', 1;

    IF @OdemeTipi IS NULL OR @OdemeTipi NOT IN (N'Nakit', N'Kart', N'QR', N'Ticket')
        THROW 50016, N'Geçersiz ödeme tipi. Geçerli değerler: Nakit, Kart, QR, Ticket.', 1;

    IF NOT EXISTS (SELECT 1 FROM Siparis WHERE SiparisID = @SiparisID)
        THROW 50011, N'Sipariş bulunamadı.', 1;

    DECLARE @SiparisTutari DECIMAL(10,2) =
        ISNULL((SELECT SUM(d.Adet * d.BirimFiyat)
                FROM SiparisDetay d
                WHERE d.SiparisID = @SiparisID), 0);
    DECLARE @Odenen DECIMAL(10,2) =
        ISNULL((SELECT SUM(o.Tutar)
                FROM Odeme o
                WHERE o.SiparisID = @SiparisID), 0);

    IF @Odenen + @Tutar > @SiparisTutari
        THROW 50017, N'Ödeme tutarı siparişin kalan tutarını aşıyor.', 1;

    INSERT INTO Odeme (SiparisID, Tutar, OdemeTipi) VALUES (@SiparisID, @Tutar, @OdemeTipi);
END
GO

CREATE OR ALTER PROCEDURE sp_OdemeListele
AS
BEGIN
    SELECT o.OdemeID, o.SiparisID, m.AdSoyad AS Musteri, o.Tutar, o.OdemeTipi
    FROM Odeme o
    JOIN Siparis s ON s.SiparisID = o.SiparisID
    JOIN Musteri m ON m.MusteriID = s.MusteriID
    ORDER BY o.OdemeID DESC;
END
GO

CREATE OR ALTER PROCEDURE sp_OdemeGuncelle
    @OdemeID INT, @Tutar DECIMAL(10,2), @OdemeTipi NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    IF @Tutar IS NULL OR @Tutar <= 0
        THROW 50015, N'Ödeme tutarı 0''dan büyük olmalıdır.', 1;

    IF @OdemeTipi IS NULL OR @OdemeTipi NOT IN (N'Nakit', N'Kart', N'QR', N'Ticket')
        THROW 50016, N'Geçersiz ödeme tipi. Geçerli değerler: Nakit, Kart, QR, Ticket.', 1;

    DECLARE @SiparisID INT =
        (SELECT SiparisID FROM Odeme WHERE OdemeID = @OdemeID);

    IF @SiparisID IS NULL
        THROW 50018, N'Ödeme kaydı bulunamadı.', 1;

    DECLARE @SiparisTutari DECIMAL(10,2) =
        ISNULL((SELECT SUM(d.Adet * d.BirimFiyat)
                FROM SiparisDetay d
                WHERE d.SiparisID = @SiparisID), 0);
    DECLARE @DigerOdenen DECIMAL(10,2) =
        ISNULL((SELECT SUM(o.Tutar)
                FROM Odeme o
                WHERE o.SiparisID = @SiparisID
                  AND o.OdemeID <> @OdemeID), 0);

    IF @DigerOdenen + @Tutar > @SiparisTutari
        THROW 50017, N'Ödeme tutarı siparişin kalan tutarını aşıyor.', 1;

    UPDATE Odeme SET Tutar = @Tutar, OdemeTipi = @OdemeTipi WHERE OdemeID = @OdemeID;
END
GO

CREATE OR ALTER PROCEDURE sp_OdemeSil
    @OdemeID INT
AS
BEGIN
    DELETE FROM Odeme WHERE OdemeID = @OdemeID;
END
GO

/* ============================================================
   STOK HAREKET
   Ekle / Guncelle / Sil, içerik stoğunu da düzeltir.
   Tip: 'Giriş' stoğu artırır, 'Çıkış' azaltır.
   ============================================================ */
CREATE OR ALTER PROCEDURE sp_StokHareketEkle
    @IcerikID INT, @Miktar DECIMAL(10,2), @Tip NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @Miktar IS NULL OR @Miktar <= 0
        THROW 50024, N'Miktar 0''dan büyük olmalıdır.', 1;
    IF @Tip IS NULL OR @Tip NOT IN (N'Giriş', N'Çıkış')
        THROW 50007, N'Tip yalnızca Giriş veya Çıkış olabilir.', 1;
    IF NOT EXISTS (SELECT 1 FROM Icerik WHERE IcerikID = @IcerikID)
        THROW 50025, N'İçerik bulunamadı.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO StokHareket (IcerikID, SiparisID, Miktar, Tip, Kaynak)
        VALUES (@IcerikID, NULL, @Miktar, @Tip, N'Manuel');

        UPDATE Icerik
        SET StokMiktari = StokMiktari + CASE WHEN @Tip = N'Giriş' THEN @Miktar ELSE -@Miktar END
        WHERE IcerikID = @IcerikID;

        IF EXISTS (SELECT 1 FROM Icerik WHERE IcerikID = @IcerikID AND StokMiktari < 0)
            THROW 50001, N'Yetersiz stok.', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_StokHareketListele
AS
BEGIN
    SELECT h.StokHareketID, i.Ad AS Icerik, h.Miktar, i.Birim, h.Tip, h.SiparisID, h.Tarih, h.Kaynak
    FROM StokHareket h
    JOIN Icerik i ON i.IcerikID = h.IcerikID
    ORDER BY h.Tarih DESC, h.StokHareketID DESC;
END
GO

CREATE OR ALTER PROCEDURE sp_StokHareketGuncelle
    @StokHareketID INT, @Miktar DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON;
    IF @Miktar IS NULL OR @Miktar <= 0
        THROW 50024, N'Miktar 0''dan büyük olmalıdır.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @IcerikID INT, @EskiMiktar DECIMAL(10,2), @Tip NVARCHAR(20),
                @Kaynak NVARCHAR(20), @SiparisID INT;
        SELECT @IcerikID = IcerikID, @EskiMiktar = Miktar, @Tip = Tip,
               @Kaynak = Kaynak, @SiparisID = SiparisID
        FROM StokHareket WHERE StokHareketID = @StokHareketID;

        IF @IcerikID IS NULL
            THROW 50008, N'Stok hareketi bulunamadı.', 1;

        -- Sipariş kaynaklı hareketler (SiparisID sonradan NULL olsa bile Kaynak='Sipariş')
        -- manuel stok hareketi gibi düzenlenemez.
        IF @SiparisID IS NOT NULL OR @Kaynak = N'Sipariş'
            THROW 50014, N'Sipariş kaynaklı stok hareketi düzenlenemez.', 1;

        UPDATE StokHareket SET Miktar = @Miktar WHERE StokHareketID = @StokHareketID;

        UPDATE Icerik
        SET StokMiktari = StokMiktari
            + CASE WHEN @Tip = N'Giriş' THEN (@Miktar - @EskiMiktar)
                   ELSE -(@Miktar - @EskiMiktar) END
        WHERE IcerikID = @IcerikID;

        IF EXISTS (SELECT 1 FROM Icerik WHERE IcerikID = @IcerikID AND StokMiktari < 0)
            THROW 50001, N'Yetersiz stok.', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_StokHareketSil
    @StokHareketID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @IcerikID INT, @Miktar DECIMAL(10,2), @Tip NVARCHAR(20),
                @Kaynak NVARCHAR(20), @SiparisID INT;
        SELECT @IcerikID = IcerikID, @Miktar = Miktar, @Tip = Tip,
               @Kaynak = Kaynak, @SiparisID = SiparisID
        FROM StokHareket WHERE StokHareketID = @StokHareketID;

        IF @IcerikID IS NULL
            THROW 50008, N'Stok hareketi bulunamadı.', 1;

        -- Sipariş kaynaklı hareketler silinemez; aksi halde stok çift yönlü bozulur.
        IF @SiparisID IS NOT NULL OR @Kaynak = N'Sipariş'
            THROW 50014, N'Sipariş kaynaklı stok hareketi silinemez.', 1;

        -- Kaydın stok etkisini geri al
        UPDATE Icerik
        SET StokMiktari = StokMiktari + CASE WHEN @Tip = N'Giriş' THEN -@Miktar ELSE @Miktar END
        WHERE IcerikID = @IcerikID;

        IF EXISTS (SELECT 1 FROM Icerik WHERE IcerikID = @IcerikID AND StokMiktari < 0)
            THROW 50001, N'Yetersiz stok, kayıt silinemez.', 1;

        DELETE FROM StokHareket WHERE StokHareketID = @StokHareketID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

/* ============================================================
   SIPARIS DURUM LOG
   (kayıtlar normalde trigger ile otomatik oluşur; bunlar yönetim içindir)
   ============================================================ */
CREATE OR ALTER PROCEDURE sp_SiparisDurumLogEkle
    @SiparisID INT, @EskiDurum NVARCHAR(50), @YeniDurum NVARCHAR(50)
AS
BEGIN
    IF @YeniDurum IS NULL
       OR @YeniDurum NOT IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal')
        THROW 50019, N'Geçersiz sipariş durumu.', 1;

    IF @EskiDurum IS NOT NULL
       AND @EskiDurum NOT IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal')
        THROW 50019, N'Geçersiz sipariş durumu.', 1;

    INSERT INTO SiparisDurumLog (SiparisID, EskiDurum, YeniDurum)
    VALUES (@SiparisID, @EskiDurum, @YeniDurum);
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDurumLogListele
    @SiparisID INT = NULL
AS
BEGIN
    SELECT LogID, SiparisID, EskiDurum, YeniDurum, Tarih
    FROM SiparisDurumLog
    WHERE @SiparisID IS NULL OR SiparisID = @SiparisID
    ORDER BY Tarih DESC, LogID DESC;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDurumLogGuncelle
    @LogID INT, @EskiDurum NVARCHAR(50), @YeniDurum NVARCHAR(50)
AS
BEGIN
    IF @YeniDurum IS NULL
       OR @YeniDurum NOT IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal')
        THROW 50019, N'Geçersiz sipariş durumu.', 1;

    IF @EskiDurum IS NOT NULL
       AND @EskiDurum NOT IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal')
        THROW 50019, N'Geçersiz sipariş durumu.', 1;

    UPDATE SiparisDurumLog SET EskiDurum = @EskiDurum, YeniDurum = @YeniDurum
    WHERE LogID = @LogID;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDurumLogSil
    @LogID INT
AS
BEGIN
    DELETE FROM SiparisDurumLog WHERE LogID = @LogID;
END
GO

/* ============================================================
   VIEW'LER
   ============================================================ */
CREATE OR ALTER VIEW vw_SiparisOzet
AS
SELECT s.SiparisID, m.AdSoyad AS Musteri, c.AdSoyad AS Calisan,
       s.Tarih, s.Durum,
       ISNULL((SELECT SUM(d.Adet * d.BirimFiyat)
               FROM SiparisDetay d
               WHERE d.SiparisID = s.SiparisID), 0) AS ToplamTutar,
       ISNULL((SELECT SUM(o.Tutar) FROM Odeme o
               WHERE o.SiparisID = s.SiparisID), 0) AS OdenenTutar
FROM Siparis s
JOIN Musteri m ON m.MusteriID = s.MusteriID
LEFT JOIN Calisan c ON c.CalisanID = s.CalisanID;
GO

CREATE OR ALTER VIEW vw_UrunStokDurumu
AS
SELECT u.UrunID, u.Ad AS Urun, k.Ad AS Kategori, u.Fiyat, u.Stok,
       CASE WHEN u.Stok <= 0 THEN N'Tükendi'
            WHEN u.Stok < 10 THEN N'Az'
            ELSE N'Yeterli' END AS StokDurumu
FROM Urun u
JOIN Kategori k ON k.KategoriID = u.KategoriID;
GO

CREATE OR ALTER VIEW vw_UrunIcerikDetay
AS
SELECT u.Ad AS Urun, i.Ad AS Icerik, ui.Miktar, i.Birim, i.StokMiktari AS MevcutStok
FROM UrunIcerik ui
JOIN Urun u   ON u.UrunID = ui.UrunID
JOIN Icerik i ON i.IcerikID = ui.IcerikID;
GO

/* ============================================================
   TEST (her satırı ayrı seçip çalıştır)
   ============================================================ */
-- SELECT * FROM vw_SiparisOzet;
-- SELECT * FROM vw_UrunStokDurumu;
-- SELECT * FROM vw_UrunIcerikDetay;
-- EXEC sp_CalisanEkle @AdSoyad = N'Elif Demir', @Gorev = N'Barista';
-- EXEC sp_CalisanListele;
-- EXEC sp_OdemeEkle @SiparisID = 12, @Tutar = 170, @OdemeTipi = N'Kart';
-- EXEC sp_OdemeListele;
-- EXEC sp_StokHareketEkle @IcerikID = 1, @Miktar = 10, @Tip = N'Giriş';
-- EXEC sp_StokHareketListele;
-- EXEC sp_IcerikListele;
