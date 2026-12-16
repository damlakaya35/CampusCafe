USE db_CampusCafe;
GO

/* ---------- MUSTERI ---------- */
CREATE OR ALTER PROCEDURE sp_MusteriEkle
    @AdSoyad NVARCHAR(100)
AS
BEGIN
    INSERT INTO Musteri (AdSoyad) VALUES (@AdSoyad);
END
GO

CREATE OR ALTER PROCEDURE sp_MusteriListele
AS
BEGIN
    SELECT MusteriID, AdSoyad FROM Musteri;
END
GO

CREATE OR ALTER PROCEDURE sp_MusteriGuncelle
    @MusteriID INT, @AdSoyad NVARCHAR(100)
AS
BEGIN
    UPDATE Musteri SET AdSoyad = @AdSoyad WHERE MusteriID = @MusteriID;
END
GO

CREATE OR ALTER PROCEDURE sp_MusteriSil
    @MusteriID INT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Siparis WHERE MusteriID = @MusteriID)
        THROW 50005, N'Müşterinin siparişleri var, silinemez.', 1;

    DELETE FROM Musteri WHERE MusteriID = @MusteriID;
END
GO

/* ---------- SIPARIS ----------
   sp_SiparisEkle, sp_SiparisGuncelle ve sp_SiparisSil tanimlari
   06_stok_takip_trigger.sql icindedir (CalisanID, StokHareket ve
   SiparisDurumLog ile uyumlu nihai surumler). Burada tekrar tanimlanmaz. */

CREATE OR ALTER PROCEDURE sp_SiparisDurumGuncelle
    @SiparisID INT,
    @Durum NVARCHAR(50)
AS
BEGIN
    IF @Durum IS NULL
       OR @Durum NOT IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal')
        THROW 50019, N'Geçersiz sipariş durumu.', 1;

    UPDATE Siparis SET Durum = @Durum WHERE SiparisID = @SiparisID;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisListele
AS
BEGIN
    SELECT s.SiparisID, m.AdSoyad AS Musteri, s.Tarih, s.Durum,
           u.Ad AS Urun, d.Adet, d.BirimFiyat AS Fiyat,
           d.Adet * d.BirimFiyat AS Tutar
    FROM Siparis s
    JOIN Musteri m ON m.MusteriID = s.MusteriID
    LEFT JOIN SiparisDetay d ON d.SiparisID = s.SiparisID
    LEFT JOIN Urun u ON u.UrunID = d.UrunID
    ORDER BY s.Tarih DESC, s.SiparisID DESC;
END
GO

/* ---------- SIPARIS DETAY ---------- */
CREATE OR ALTER PROCEDURE sp_SiparisDetayEkle
    @SiparisID INT, @UrunID INT, @Adet INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @Adet IS NULL OR @Adet <= 0
        THROW 50010, N'Adet 0''dan büyük olmalıdır.', 1;

    IF NOT EXISTS (SELECT 1 FROM Siparis WHERE SiparisID = @SiparisID)
        THROW 50011, N'Sipariş bulunamadı.', 1;

    DECLARE @BirimFiyat DECIMAL(8,2);
    SELECT @BirimFiyat = Fiyat FROM Urun WHERE UrunID = @UrunID;

    IF @BirimFiyat IS NULL
        THROW 50012, N'Ürün bulunamadı.', 1;

    INSERT INTO SiparisDetay (SiparisID, UrunID, Adet, BirimFiyat)
    VALUES (@SiparisID, @UrunID, @Adet, @BirimFiyat);
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDetayListele
    @SiparisID INT
AS
BEGIN
    SELECT d.DetayID, u.Ad AS Urun, d.Adet, d.BirimFiyat AS Fiyat,
           d.Adet * d.BirimFiyat AS Tutar
    FROM SiparisDetay d
    JOIN Urun u ON u.UrunID = d.UrunID
    WHERE d.SiparisID = @SiparisID;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDetayGuncelle
    @DetayID INT, @Adet INT
AS
BEGIN
    IF @Adet IS NULL OR @Adet <= 0
        THROW 50010, N'Adet 0''dan büyük olmalıdır.', 1;

    UPDATE SiparisDetay SET Adet = @Adet WHERE DetayID = @DetayID;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDetaySil
    @DetayID INT
AS
BEGIN
    DELETE FROM SiparisDetay WHERE DetayID = @DetayID;
END
GO

/* ---------- TEST ---------- */
-- EXEC sp_MusteriListele;
-- EXEC sp_SiparisEkle @MusteriID = 1;
-- EXEC sp_SiparisDetayEkle @SiparisID = 1, @UrunID = 1, @Adet = 2;
-- EXEC sp_SiparisListele;
-- EXEC sp_SiparisDetayListele @SiparisID = 1;
-- EXEC sp_SiparisDetayGuncelle @DetayID = 1, @Adet = 3;
