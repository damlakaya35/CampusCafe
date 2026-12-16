USE db_CampusCafe;
GO

/* ---------- URUN (Ekle ve Listele zaten var) ---------- */
CREATE OR ALTER PROCEDURE sp_UrunGuncelle
    @UrunID INT, @Ad NVARCHAR(100), @Fiyat DECIMAL(8,2), @Stok INT,
    @Icerik NVARCHAR(300), @UretimTarihi DATE, @KategoriID INT
AS
BEGIN
    UPDATE Urun
    SET Ad = @Ad, Fiyat = @Fiyat, Stok = @Stok, Icerik = @Icerik,
        UretimTarihi = @UretimTarihi, KategoriID = @KategoriID
    WHERE UrunID = @UrunID;
END
GO

CREATE OR ALTER PROCEDURE sp_UrunSil
    @UrunID INT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM SiparisDetay WHERE UrunID = @UrunID)
        THROW 50002, N'Bu ürün siparişlerde kullanıldığı için silinemez.', 1;

    IF EXISTS (SELECT 1 FROM UrunIcerik WHERE UrunID = @UrunID)
        THROW 50009, N'Bu ürün bir tarifte (içerik) kullanıldığı için silinemez.', 1;

    DELETE FROM Urun WHERE UrunID = @UrunID;
END
GO

/* ---------- KATEGORI ---------- */
CREATE OR ALTER PROCEDURE sp_KategoriEkle
    @Ad NVARCHAR(100)
AS
BEGIN
    INSERT INTO Kategori (Ad) VALUES (@Ad);
END
GO

CREATE OR ALTER PROCEDURE sp_KategoriListele
AS
BEGIN
    SELECT KategoriID, Ad FROM Kategori;
END
GO

CREATE OR ALTER PROCEDURE sp_KategoriGuncelle
    @KategoriID INT, @Ad NVARCHAR(100)
AS
BEGIN
    UPDATE Kategori SET Ad = @Ad WHERE KategoriID = @KategoriID;
END
GO

CREATE OR ALTER PROCEDURE sp_KategoriSil
    @KategoriID INT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Urun WHERE KategoriID = @KategoriID)
        THROW 50003, N'Bu kategoride ürün var, silinemez.', 1;

    DELETE FROM Kategori WHERE KategoriID = @KategoriID;
END
GO

/* ---------- TEST ---------- */
-- EXEC sp_KategoriListele;
-- EXEC sp_UrunGuncelle @UrunID=5, @Ad=N'Latte', @Fiyat=90, @Stok=24,
--      @Icerik=N'Süt, espresso', @UretimTarihi='2026-12-05', @KategoriID=1;
-- EXEC sp_UrunListele;
