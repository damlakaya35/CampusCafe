USE db_CampusCafe;
GO

/* ============================================================
   TEMEL TABLOLAR ICIN PK DISI INDEX'LER

   Not: Stok trigger'lari 06_stok_takip_trigger.sql icinde,
        ek trigger'lar 09_trigger_gelistirmeleri.sql icindedir.
        Bu dosyada trigger tanimi YOKTUR; boylece 06 tarafindan
        tanimlanan guncel trigger surumleri ezilmez.
   ============================================================ */

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Siparis_MusteriID'
                 AND object_id = OBJECT_ID(N'dbo.Siparis'))
    CREATE NONCLUSTERED INDEX IX_Siparis_MusteriID ON Siparis(MusteriID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_SiparisDetay_SiparisID'
                 AND object_id = OBJECT_ID(N'dbo.SiparisDetay'))
    CREATE NONCLUSTERED INDEX IX_SiparisDetay_SiparisID ON SiparisDetay(SiparisID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_SiparisDetay_UrunID'
                 AND object_id = OBJECT_ID(N'dbo.SiparisDetay'))
    CREATE NONCLUSTERED INDEX IX_SiparisDetay_UrunID ON SiparisDetay(UrunID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Urun_KategoriID'
                 AND object_id = OBJECT_ID(N'dbo.Urun'))
    CREATE NONCLUSTERED INDEX IX_Urun_KategoriID ON Urun(KategoriID);
GO
