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

/* ---------- SIPARIS ---------- */
-- Yeni sipariş açar ve oluşan SiparisID'yi döndürür
CREATE OR ALTER PROCEDURE sp_SiparisEkle
    @MusteriID INT,
    @Durum NVARCHAR(50) = N'Hazırlanıyor'
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Siparis (MusteriID, Tarih, Durum)
    VALUES (@MusteriID, GETDATE(), @Durum);

    SELECT SCOPE_IDENTITY() AS SiparisID;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDurumGuncelle
    @SiparisID INT,
    @Durum NVARCHAR(50)
AS
BEGIN
    UPDATE Siparis SET Durum = @Durum WHERE SiparisID = @SiparisID;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisListele
AS
BEGIN
    SELECT s.SiparisID, m.AdSoyad AS Musteri, s.Tarih, s.Durum,
           u.Ad AS Urun, d.Adet, u.Fiyat,
           d.Adet * u.Fiyat AS Tutar
    FROM Siparis s
    JOIN Musteri m ON m.MusteriID = s.MusteriID
    LEFT JOIN SiparisDetay d ON d.SiparisID = s.SiparisID
    LEFT JOIN Urun u ON u.UrunID = d.UrunID
    ORDER BY s.Tarih DESC, s.SiparisID DESC;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisSil
    @SiparisID INT
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM SiparisDetay WHERE SiparisID = @SiparisID;
        DELETE FROM Siparis WHERE SiparisID = @SiparisID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

/* ---------- SIPARIS DETAY ---------- */
CREATE OR ALTER PROCEDURE sp_SiparisDetayEkle
    @SiparisID INT, @UrunID INT, @Adet INT
AS
BEGIN
    INSERT INTO SiparisDetay (SiparisID, UrunID, Adet)
    VALUES (@SiparisID, @UrunID, @Adet);
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDetayListele
    @SiparisID INT
AS
BEGIN
    SELECT d.DetayID, u.Ad AS Urun, d.Adet, u.Fiyat, d.Adet * u.Fiyat AS Tutar
    FROM SiparisDetay d
    JOIN Urun u ON u.UrunID = d.UrunID
    WHERE d.SiparisID = @SiparisID;
END
GO

CREATE OR ALTER PROCEDURE sp_SiparisDetayGuncelle
    @DetayID INT, @Adet INT
AS
BEGIN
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
-- EXEC sp_SiparisDetayEkle @SiparisID = 1, @UrunID = 5, @Adet = 2;
-- EXEC sp_SiparisListele;
-- EXEC sp_SiparisDetayListele @SiparisID = 1;