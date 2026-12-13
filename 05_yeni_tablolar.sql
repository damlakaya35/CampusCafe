USE db_CampusCafe;
GO



/* ---------- ICERIK (malzeme stoğu) ---------- */
IF OBJECT_ID('dbo.Icerik') IS NULL
CREATE TABLE Icerik (
    IcerikID    INT IDENTITY(1,1) PRIMARY KEY,
    Ad          NVARCHAR(100) NOT NULL,
    StokMiktari DECIMAL(10,2) NOT NULL DEFAULT 0,
    Birim       NVARCHAR(20)  NOT NULL
);
GO

/* ---------- URUN - ICERIK (hangi üründe ne kadar malzeme var) ---------- */
IF OBJECT_ID('dbo.UrunIcerik') IS NULL
CREATE TABLE UrunIcerik (
    UrunIcerikID INT IDENTITY(1,1) PRIMARY KEY,
    UrunID       INT NOT NULL,
    IcerikID     INT NOT NULL,
    Miktar       DECIMAL(10,2) NOT NULL,
    CONSTRAINT FK_UrunIcerik_Urun   FOREIGN KEY (UrunID)   REFERENCES Urun(UrunID),
    CONSTRAINT FK_UrunIcerik_Icerik FOREIGN KEY (IcerikID) REFERENCES Icerik(IcerikID),
    CONSTRAINT UQ_UrunIcerik UNIQUE (UrunID, IcerikID)
);
GO

/* ---------- CALISAN ---------- */
IF OBJECT_ID('dbo.Calisan') IS NULL
CREATE TABLE Calisan (
    CalisanID INT IDENTITY(1,1) PRIMARY KEY,
    AdSoyad   NVARCHAR(100) NOT NULL,
    Gorev     NVARCHAR(50)  NULL
);
GO

/* Siparişi alan çalışan (Calisan tablosunu bağlar) */
IF COL_LENGTH('dbo.Siparis', 'CalisanID') IS NULL
BEGIN
    ALTER TABLE Siparis ADD CalisanID INT NULL;
    ALTER TABLE Siparis ADD CONSTRAINT FK_Siparis_Calisan
        FOREIGN KEY (CalisanID) REFERENCES Calisan(CalisanID);
END
GO

/* ---------- ODEME ---------- */
IF OBJECT_ID('dbo.Odeme') IS NULL
CREATE TABLE Odeme (
    OdemeID   INT IDENTITY(1,1) PRIMARY KEY,
    SiparisID INT NOT NULL,
    Tutar     DECIMAL(10,2) NOT NULL,
    OdemeTipi NVARCHAR(30)  NOT NULL,
    CONSTRAINT FK_Odeme_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID)
);
GO

/* ---------- STOK HAREKET (stok takibi: giriş ve çıkış kayıtları) ---------- */
IF OBJECT_ID('dbo.StokHareket') IS NULL
CREATE TABLE StokHareket (
    StokHareketID INT IDENTITY(1,1) PRIMARY KEY,
    IcerikID      INT NOT NULL,
    SiparisID     INT NULL,              -- siparişten kaynaklanan çıkışlarda dolu
    Miktar        DECIMAL(10,2) NOT NULL,
    Tip           NVARCHAR(20)  NOT NULL, -- 'Giriş' veya 'Çıkış'
    Tarih         DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_StokHareket_Icerik  FOREIGN KEY (IcerikID)  REFERENCES Icerik(IcerikID),
    CONSTRAINT FK_StokHareket_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID)
);
GO

/* ---------- SIPARIS DURUM LOG (sipariş takibi: durum geçmişi) ---------- */
IF OBJECT_ID('dbo.SiparisDurumLog') IS NULL
CREATE TABLE SiparisDurumLog (
    LogID      INT IDENTITY(1,1) PRIMARY KEY,
    SiparisID  INT NOT NULL,
    EskiDurum  NVARCHAR(50) NULL,
    YeniDurum  NVARCHAR(50) NOT NULL,
    Tarih      DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_SiparisDurumLog_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID)
);
GO

/* ---------- KONTROL (11 tablo olmalı) ---------- */
-- SELECT name FROM sys.tables ORDER BY name
