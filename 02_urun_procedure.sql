USE db_CampusCafe;
GO

CREATE OR ALTER PROCEDURE sp_UrunListele
AS
BEGIN
    SELECT u.UrunID, u.Ad, u.Fiyat, u.Stok, u.Icerik,
           u.UretimTarihi, k.Ad AS Kategori
    FROM Urun u
    JOIN Kategori k ON k.KategoriID = u.KategoriID;
END
GO

CREATE OR ALTER PROCEDURE sp_UrunEkle
    @Ad NVARCHAR(100), @Fiyat DECIMAL(8,2), @Stok INT,
    @Icerik NVARCHAR(300), @UretimTarihi DATE, @KategoriID INT
AS
BEGIN
    INSERT INTO Urun (Ad, Fiyat, Stok, Icerik, UretimTarihi, KategoriID)
    VALUES (@Ad, @Fiyat, @Stok, @Icerik, @UretimTarihi, @KategoriID);
END
GO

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
    DELETE FROM Urun WHERE UrunID = @UrunID;
END
GO

EXEC sp_UrunListele;
/*
"ekle" buttuno basıncasp-urunekleyi çalıtıracak 
/*