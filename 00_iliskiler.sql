USE db_CampusCafe;
GO

ALTER TABLE Siparis
ADD CONSTRAINT FK_Siparis_Musteri
FOREIGN KEY (MusteriID) REFERENCES Musteri(MusteriID);

ALTER TABLE SiparisDetay
ADD CONSTRAINT FK_SiparisDetay_Siparis
FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID);

ALTER TABLE SiparisDetay
ADD CONSTRAINT FK_SiparisDetay_Urun
FOREIGN KEY (UrunID) REFERENCES Urun(UrunID);