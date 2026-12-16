USE db_CampusCafe;
GO

/* ============================================================
   ORNEK VERI
   - 06_stok_takip_trigger.sql icindeki tariflerin eslesmesi icin
     urun adlari (Latte, Americano, Cheesecake, Brownie, Limonata)
     birebir ayni yazilmistir.
   - Tekrar calistirilabilir: ayni kayit varsa eklenmez.
   ============================================================ */

/* ---------- KATEGORILER ---------- */
IF NOT EXISTS (SELECT 1 FROM Kategori WHERE Ad = N'Kahve')
    INSERT INTO Kategori (Ad) VALUES (N'Kahve');
IF NOT EXISTS (SELECT 1 FROM Kategori WHERE Ad = N'Tatlı')
    INSERT INTO Kategori (Ad) VALUES (N'Tatlı');
IF NOT EXISTS (SELECT 1 FROM Kategori WHERE Ad = N'Soğuk İçecek')
    INSERT INTO Kategori (Ad) VALUES (N'Soğuk İçecek');

/* ---------- URUNLER ---------- */
DECLARE @KahveID INT = (SELECT TOP 1 KategoriID FROM Kategori WHERE Ad = N'Kahve');
DECLARE @TatliID INT = (SELECT TOP 1 KategoriID FROM Kategori WHERE Ad = N'Tatlı');
DECLARE @SogukID INT = (SELECT TOP 1 KategoriID FROM Kategori WHERE Ad = N'Soğuk İçecek');

IF NOT EXISTS (SELECT 1 FROM Urun WHERE Ad = N'Latte')
    INSERT INTO Urun (Ad, Fiyat, Stok, Icerik, UretimTarihi, KategoriID)
    VALUES (N'Latte', 90.00, 50, N'Süt, espresso', DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), @KahveID);

IF NOT EXISTS (SELECT 1 FROM Urun WHERE Ad = N'Americano')
    INSERT INTO Urun (Ad, Fiyat, Stok, Icerik, UretimTarihi, KategoriID)
    VALUES (N'Americano', 80.00, 60, N'Espresso, su', DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), @KahveID);

IF NOT EXISTS (SELECT 1 FROM Urun WHERE Ad = N'Cheesecake')
    INSERT INTO Urun (Ad, Fiyat, Stok, Icerik, UretimTarihi, KategoriID)
    VALUES (N'Cheesecake', 120.00, 20, N'Krem peynir, yumurta, un, bisküvi', DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), @TatliID);

IF NOT EXISTS (SELECT 1 FROM Urun WHERE Ad = N'Brownie')
    INSERT INTO Urun (Ad, Fiyat, Stok, Icerik, UretimTarihi, KategoriID)
    VALUES (N'Brownie', 110.00, 25, N'Çikolata, un, yumurta, fındık', DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), @TatliID);

IF NOT EXISTS (SELECT 1 FROM Urun WHERE Ad = N'Limonata')
    INSERT INTO Urun (Ad, Fiyat, Stok, Icerik, UretimTarihi, KategoriID)
    VALUES (N'Limonata', 70.00, 40, N'Limon, su, şeker', DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), @SogukID);

/* ---------- MUSTERILER ---------- */
IF NOT EXISTS (SELECT 1 FROM Musteri WHERE AdSoyad = N'Ayşe Yılmaz')
    INSERT INTO Musteri (AdSoyad) VALUES (N'Ayşe Yılmaz');
IF NOT EXISTS (SELECT 1 FROM Musteri WHERE AdSoyad = N'Mehmet Kaya')
    INSERT INTO Musteri (AdSoyad) VALUES (N'Mehmet Kaya');
IF NOT EXISTS (SELECT 1 FROM Musteri WHERE AdSoyad = N'Zeynep Çelik')
    INSERT INTO Musteri (AdSoyad) VALUES (N'Zeynep Çelik');
GO
