USE db_CampusCafe;
GO

/* ============================================================
   YENI TABLOLAR (mevcut kurulumda tablo varsa oldugu gibi kalir;
   eksik kısıtlar ve Kaynak sütunu 08_sema_guncellemeleri.sql'de tamamlanir)
   ============================================================ */

/* ---------- ICERIK (malzeme stoğu) ---------- */
IF OBJECT_ID(N'dbo.Icerik', N'U') IS NULL
CREATE TABLE dbo.Icerik (
    IcerikID    INT IDENTITY(1,1) NOT NULL,
    Ad          NVARCHAR(100) NOT NULL,
    StokMiktari DECIMAL(10,2) NOT NULL CONSTRAINT DF_Icerik_StokMiktari DEFAULT (0),
    Birim       NVARCHAR(20)  NOT NULL,
    CONSTRAINT PK_Icerik PRIMARY KEY (IcerikID),
    CONSTRAINT CK_Icerik_Ad CHECK (LEN(LTRIM(RTRIM(Ad))) > 0),
    CONSTRAINT CK_Icerik_Birim CHECK (LEN(LTRIM(RTRIM(Birim))) > 0)
);
GO

/* ---------- URUN - ICERIK (hangi üründe ne kadar malzeme var) ---------- */
IF OBJECT_ID(N'dbo.UrunIcerik', N'U') IS NULL
CREATE TABLE dbo.UrunIcerik (
    UrunIcerikID INT IDENTITY(1,1) NOT NULL,
    UrunID       INT NOT NULL,
    IcerikID     INT NOT NULL,
    Miktar       DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_UrunIcerik PRIMARY KEY (UrunIcerikID),
    CONSTRAINT FK_UrunIcerik_Urun   FOREIGN KEY (UrunID)   REFERENCES Urun(UrunID),
    CONSTRAINT FK_UrunIcerik_Icerik FOREIGN KEY (IcerikID) REFERENCES Icerik(IcerikID),
    CONSTRAINT UQ_UrunIcerik UNIQUE (UrunID, IcerikID),
    CONSTRAINT CK_UrunIcerik_Miktar CHECK (Miktar > 0)
);
GO

/* ---------- CALISAN ---------- */
IF OBJECT_ID(N'dbo.Calisan', N'U') IS NULL
CREATE TABLE dbo.Calisan (
    CalisanID INT IDENTITY(1,1) NOT NULL,
    AdSoyad   NVARCHAR(100) NOT NULL,
    Gorev     NVARCHAR(50)  NULL,
    CONSTRAINT PK_Calisan PRIMARY KEY (CalisanID),
    CONSTRAINT CK_Calisan_AdSoyad CHECK (LEN(LTRIM(RTRIM(AdSoyad))) > 0)
);
GO

/* Siparişi alan çalışan (Calisan tablosunu bağlar) */
IF COL_LENGTH(N'dbo.Siparis', N'CalisanID') IS NULL
    ALTER TABLE dbo.Siparis ADD CalisanID INT NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Siparis_Calisan')
    ALTER TABLE dbo.Siparis
    ADD CONSTRAINT FK_Siparis_Calisan
    FOREIGN KEY (CalisanID) REFERENCES dbo.Calisan(CalisanID);
GO

/* ---------- ODEME ---------- */
IF OBJECT_ID(N'dbo.Odeme', N'U') IS NULL
CREATE TABLE dbo.Odeme (
    OdemeID   INT IDENTITY(1,1) NOT NULL,
    SiparisID INT NOT NULL,
    Tutar     DECIMAL(10,2) NOT NULL,
    OdemeTipi NVARCHAR(30)  NOT NULL,
    CONSTRAINT PK_Odeme PRIMARY KEY (OdemeID),
    CONSTRAINT FK_Odeme_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID),
    CONSTRAINT CK_Odeme_Tutar CHECK (Tutar > 0),
    CONSTRAINT CK_Odeme_OdemeTipi CHECK (OdemeTipi IN (N'Nakit', N'Kart', N'QR', N'Ticket'))
);
GO

/* ---------- STOK HAREKET (stok takibi: giriş ve çıkış kayıtları) ---------- */
IF OBJECT_ID(N'dbo.StokHareket', N'U') IS NULL
CREATE TABLE dbo.StokHareket (
    StokHareketID INT IDENTITY(1,1) NOT NULL,
    IcerikID      INT NOT NULL,
    SiparisID     INT NULL,              -- siparişten kaynaklanan çıkışlarda dolu
    Miktar        DECIMAL(10,2) NOT NULL,
    Tip           NVARCHAR(20)  NOT NULL, -- 'Giriş' veya 'Çıkış'
    Kaynak        NVARCHAR(20)  NOT NULL CONSTRAINT DF_StokHareket_Kaynak DEFAULT (N'Manuel'), -- 'Manuel' veya 'Sipariş'
    Tarih         DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_StokHareket PRIMARY KEY (StokHareketID),
    CONSTRAINT FK_StokHareket_Icerik  FOREIGN KEY (IcerikID)  REFERENCES Icerik(IcerikID),
    CONSTRAINT FK_StokHareket_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID),
    CONSTRAINT CK_StokHareket_Miktar CHECK (Miktar > 0),
    CONSTRAINT CK_StokHareket_Tip CHECK (Tip IN (N'Giriş', N'Çıkış')),
    CONSTRAINT CK_StokHareket_Kaynak CHECK (Kaynak IN (N'Manuel', N'Sipariş'))
);
GO

/* ---------- SIPARIS DURUM LOG (sipariş takibi: durum geçmişi) ---------- */
IF OBJECT_ID(N'dbo.SiparisDurumLog', N'U') IS NULL
CREATE TABLE dbo.SiparisDurumLog (
    LogID      INT IDENTITY(1,1) NOT NULL,
    SiparisID  INT NOT NULL,
    EskiDurum  NVARCHAR(50) NULL,
    YeniDurum  NVARCHAR(50) NOT NULL,
    Tarih      DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_SiparisDurumLog PRIMARY KEY (LogID),
    CONSTRAINT FK_SiparisDurumLog_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID),
    CONSTRAINT CK_SiparisDurumLog_YeniDurum CHECK (YeniDurum IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal')),
    CONSTRAINT CK_SiparisDurumLog_EskiDurum CHECK (EskiDurum IS NULL OR EskiDurum IN (N'Alındı', N'Hazırlanıyor', N'Hazır', N'Teslim Edildi', N'İptal'))
);
GO

/* ============================================================
   YENI TABLOLARIN FK SUTUNLARI ICIN PK DISI INDEX'LER
   ============================================================ */

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Odeme_SiparisID'
                 AND object_id = OBJECT_ID(N'dbo.Odeme'))
    CREATE NONCLUSTERED INDEX IX_Odeme_SiparisID ON dbo.Odeme(SiparisID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_StokHareket_IcerikID'
                 AND object_id = OBJECT_ID(N'dbo.StokHareket'))
    CREATE NONCLUSTERED INDEX IX_StokHareket_IcerikID ON dbo.StokHareket(IcerikID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_StokHareket_SiparisID'
                 AND object_id = OBJECT_ID(N'dbo.StokHareket'))
    CREATE NONCLUSTERED INDEX IX_StokHareket_SiparisID ON dbo.StokHareket(SiparisID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_SiparisDurumLog_SiparisID'
                 AND object_id = OBJECT_ID(N'dbo.SiparisDurumLog'))
    CREATE NONCLUSTERED INDEX IX_SiparisDurumLog_SiparisID ON dbo.SiparisDurumLog(SiparisID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_UrunIcerik_IcerikID'
                 AND object_id = OBJECT_ID(N'dbo.UrunIcerik'))
    CREATE NONCLUSTERED INDEX IX_UrunIcerik_IcerikID ON dbo.UrunIcerik(IcerikID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Siparis_CalisanID'
                 AND object_id = OBJECT_ID(N'dbo.Siparis'))
    CREATE NONCLUSTERED INDEX IX_Siparis_CalisanID ON dbo.Siparis(CalisanID);
GO

/* ---------- KONTROL (11 tablo olmali) ---------- */
-- SELECT name FROM sys.tables ORDER BY name
-- SELECT t.name AS Tablo, i.name AS IndexAdi
-- FROM sys.indexes i JOIN sys.tables t ON t.object_id = i.object_id
-- WHERE i.name IS NOT NULL AND i.is_primary_key = 0
-- ORDER BY t.name, i.name;
