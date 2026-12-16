/* ============================================================
   CampusCafe - TEMEL SEMA
   Calistirma sirasi: 1
   - Veritabani yoksa olusturur.
   - Temel tablolari (Kategori, Urun, Musteri, Siparis, SiparisDetay)
     yoksa olusturur; mevcut tablolari silmez/degistirmez.
   - SiparisDetay.BirimFiyat sutunu yoksa ekler ve eski kayitlarin
     fiyatini Urun.Fiyat uzerinden doldurur.
   ============================================================ */

IF DB_ID(N'db_CampusCafe') IS NULL
    CREATE DATABASE db_CampusCafe;
GO

USE db_CampusCafe;
GO

IF OBJECT_ID(N'dbo.Kategori', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Kategori (
        KategoriID INT IDENTITY(1,1) NOT NULL,
        Ad         NVARCHAR(100) NOT NULL,
        CONSTRAINT PK_Kategori PRIMARY KEY (KategoriID),
        CONSTRAINT CK_Kategori_Ad CHECK (LEN(LTRIM(RTRIM(Ad))) > 0)
    );
END
GO

IF OBJECT_ID(N'dbo.Urun', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Urun (
        UrunID       INT IDENTITY(1,1) NOT NULL,
        Ad           NVARCHAR(100) NOT NULL,
        Fiyat        DECIMAL(8,2) NOT NULL CONSTRAINT DF_Urun_Fiyat DEFAULT (0),
        Stok         INT NOT NULL CONSTRAINT DF_Urun_Stok DEFAULT (0),
        Icerik       NVARCHAR(300) NULL,
        UretimTarihi DATE NULL,
        KategoriID   INT NOT NULL,
        CONSTRAINT PK_Urun PRIMARY KEY (UrunID),
        CONSTRAINT CK_Urun_Ad CHECK (LEN(LTRIM(RTRIM(Ad))) > 0),
        CONSTRAINT CK_Urun_Fiyat CHECK (Fiyat >= 0)
    );
END
GO

IF OBJECT_ID(N'dbo.Musteri', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Musteri (
        MusteriID INT IDENTITY(1,1) NOT NULL,
        AdSoyad   NVARCHAR(100) NOT NULL,
        CONSTRAINT PK_Musteri PRIMARY KEY (MusteriID),
        CONSTRAINT CK_Musteri_AdSoyad CHECK (LEN(LTRIM(RTRIM(AdSoyad))) > 0)
    );
END
GO

IF OBJECT_ID(N'dbo.Siparis', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Siparis (
        SiparisID INT IDENTITY(1,1) NOT NULL,
        MusteriID INT NOT NULL,
        Tarih     DATETIME NOT NULL CONSTRAINT DF_Siparis_Tarih DEFAULT (GETDATE()),
        Durum     NVARCHAR(50) NOT NULL CONSTRAINT DF_Siparis_Durum DEFAULT (N'Hazırlanıyor'),
        CONSTRAINT PK_Siparis PRIMARY KEY (SiparisID),
        CONSTRAINT CK_Siparis_Durum CHECK (Durum IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal'))
    );
END
GO

IF OBJECT_ID(N'dbo.SiparisDetay', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiparisDetay (
        DetayID    INT IDENTITY(1,1) NOT NULL,
        SiparisID  INT NOT NULL,
        UrunID     INT NOT NULL,
        Adet       INT NOT NULL,
        BirimFiyat DECIMAL(8,2) NOT NULL CONSTRAINT DF_SiparisDetay_BirimFiyat DEFAULT (0),
        CONSTRAINT PK_SiparisDetay PRIMARY KEY (DetayID),
        CONSTRAINT CK_SiparisDetay_Adet CHECK (Adet > 0),
        CONSTRAINT CK_SiparisDetay_BirimFiyat CHECK (BirimFiyat >= 0)
    );
END
GO

/* ---------- MEVCUT VERITABANI ICIN BirimFiyat GECISI ---------- */
IF COL_LENGTH(N'dbo.SiparisDetay', N'BirimFiyat') IS NULL
    ALTER TABLE dbo.SiparisDetay ADD BirimFiyat DECIMAL(8,2) NULL;
GO

/* Sütun artik kesin olarak var; eski kayitlari Urun.Fiyat ile doldur */
UPDATE d
SET d.BirimFiyat = u.Fiyat
FROM dbo.SiparisDetay d
JOIN dbo.Urun u ON u.UrunID = d.UrunID
WHERE d.BirimFiyat IS NULL;

/* Ürünü bulunmayan/bozuk eski kayit kaldiysa 0 ile doldur */
UPDATE dbo.SiparisDetay
SET BirimFiyat = 0
WHERE BirimFiyat IS NULL;
GO

IF EXISTS (SELECT 1 FROM sys.columns
           WHERE object_id = OBJECT_ID(N'dbo.SiparisDetay')
             AND name = N'BirimFiyat'
             AND is_nullable = 1)
    ALTER TABLE dbo.SiparisDetay ALTER COLUMN BirimFiyat DECIMAL(8,2) NOT NULL;
GO

IF NOT EXISTS (SELECT 1
               FROM sys.default_constraints dc
               JOIN sys.columns c
                 ON c.object_id = dc.parent_object_id
                AND c.column_id = dc.parent_column_id
               WHERE dc.parent_object_id = OBJECT_ID(N'dbo.SiparisDetay')
                 AND c.name = N'BirimFiyat')
    ALTER TABLE dbo.SiparisDetay
        ADD CONSTRAINT DF_SiparisDetay_BirimFiyat DEFAULT (0) FOR BirimFiyat;
GO
