USE db_CampusCafe;
GO

/* ---------- URUN LISTELE / EKLE ----------
   sp_UrunGuncelle ve sp_UrunSil tanimlari 01_urun_kategori_crud.sql icindedir.
   Burada tekrar tanimlanmaz; boylece korumali surumler ezilmez. */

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

/* ---------- TEST ---------- */
-- EXEC sp_UrunEkle @Ad = N'Latte', @Fiyat = 90, @Stok = 25,
--      @Icerik = N'Sut, espresso', @UretimTarihi = '2026-12-05', @KategoriID = 1;
-- EXEC sp_UrunListele;
