USE db_CampusCafe;
GO

/* ---------- En pahalı ürün ---------- */
-- WITH TIES: aynı fiyatta birden fazla ürün varsa hepsini getirir
CREATE OR ALTER PROCEDURE sp_EnPahaliUrun
AS
BEGIN
    SELECT TOP 1 WITH TIES
           u.UrunID, u.Ad, u.Fiyat, k.Ad AS Kategori
    FROM Urun u
    JOIN Kategori k ON k.KategoriID = u.KategoriID
    ORDER BY u.Fiyat DESC;
END
GO

/* ---------- En çok ürün satın alan müşteri ---------- */
-- Toplam alınan ürün adedine göre
CREATE OR ALTER PROCEDURE sp_EnCokUrunAlanMusteri
AS
BEGIN
    SELECT TOP 1 WITH TIES
           m.MusteriID, m.AdSoyad, SUM(d.Adet) AS ToplamAdet
    FROM Musteri m
    JOIN Siparis s ON s.MusteriID = m.MusteriID
    JOIN SiparisDetay d ON d.SiparisID = s.SiparisID
    GROUP BY m.MusteriID, m.AdSoyad
    ORDER BY SUM(d.Adet) DESC;
END
GO

/* ---------- TEST ---------- */
-- EXEC sp_EnPahaliUrun;
-- EXEC sp_EnCokUrunAlanMusteri;
