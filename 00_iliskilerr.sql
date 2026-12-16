USE db_CampusCafe;
GO

/* ============================================================
   TEMEL TABLO ILISKILERI (FOREIGN KEY)
   Tekrar calistirilabilir: ayni isimli FK varsa atlanir.
   ============================================================ */

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Siparis_Musteri')
    ALTER TABLE dbo.Siparis
    ADD CONSTRAINT FK_Siparis_Musteri
    FOREIGN KEY (MusteriID) REFERENCES dbo.Musteri(MusteriID);

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_SiparisDetay_Siparis')
    ALTER TABLE dbo.SiparisDetay
    ADD CONSTRAINT FK_SiparisDetay_Siparis
    FOREIGN KEY (SiparisID) REFERENCES dbo.Siparis(SiparisID);

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_SiparisDetay_Urun')
    ALTER TABLE dbo.SiparisDetay
    ADD CONSTRAINT FK_SiparisDetay_Urun
    FOREIGN KEY (UrunID) REFERENCES dbo.Urun(UrunID);

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Urun_Kategori')
    ALTER TABLE dbo.Urun
    ADD CONSTRAINT FK_Urun_Kategori
    FOREIGN KEY (KategoriID) REFERENCES dbo.Kategori(KategoriID);
GO
