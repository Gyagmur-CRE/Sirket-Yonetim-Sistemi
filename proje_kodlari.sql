-- ========================================================
-- 1. BLOK: VERİ TABANINI DOĞRUDAN C SÜRÜCÜSÜNDE OLUŞTURMA
-- ========================================================
CREATE DATABASE SirketYonetimDB
ON PRIMARY (
    NAME = SirketYonetim_Data,
    FILENAME = 'C:\SirketVeritabani\SirketYonetimDB.mdf',
    SIZE = 8MB,
    MAXSIZE = Unlimited,
    FILEGROWTH = 64MB
)
LOG ON (
    NAME = SirketYonetim_Log,
    FILENAME = 'C:\SirketVeritabani\SirketYonetimDB_log.ldf',
    SIZE = 8MB,
    MAXSIZE = 2GB,
    FILEGROWTH = 64MB
);
GO

USE SirketYonetimDB;
GO

-- ========================================================
-- 2. BLOK: TABLOLARIN OLUŞTURULMASI
-- ========================================================
CREATE TABLE Departmanlar (
    DepartmanID INT IDENTITY(1,1) PRIMARY KEY,
    DepartmanAdi VARCHAR(100) NOT NULL
);

CREATE TABLE Meslekler (
    MeslekID INT IDENTITY(1,1) PRIMARY KEY,
    MeslekUnvani VARCHAR(100) NOT NULL
);

CREATE TABLE Personeller (
    PersonelID INT IDENTITY(1,1) PRIMARY KEY,
    Ad VARCHAR(50) NOT NULL,
    Soyad VARCHAR(50) NOT NULL,
    Maas DECIMAL(10,2) NOT NULL,
    KayitTarihi DATETIME DEFAULT GETDATE(),
    DepartmanID INT,
    MeslekID INT,
    FOREIGN KEY (DepartmanID) REFERENCES Departmanlar(DepartmanID),
    FOREIGN KEY (MeslekID) REFERENCES Meslekler(MeslekID)
);
GO

-- ========================================================
-- 3. BLOK: İLK VERİLERİN EKLENMESİ (INSERT)
-- ========================================================
INSERT INTO Departmanlar (DepartmanAdi) VALUES ('Yazılım'), ('İK'), ('Finans');
INSERT INTO Meslekler (MeslekUnvani) VALUES ('Mühendis'), ('Uzman'), ('Stajyer');
GO

-- ========================================================
-- 4. BLOK: INDEX, VIEW VE FUNCTION YAPILARI
-- ========================================================
CREATE NONCLUSTERED INDEX IX_Personel_AdSoyad ON Personeller(Ad, Soyad);
GO

CREATE VIEW VeriListeleView AS
SELECT 
    p.PersonelID, p.Ad, p.Soyad, p.Maas,
    d.DepartmanAdi, m.MeslekUnvani
FROM Personeller p
INNER JOIN Departmanlar d ON p.DepartmanID = d.DepartmanID
INNER JOIN Meslekler m ON p.MeslekID = m.MeslekID;
GO

CREATE FUNCTION fn_VergiHesapla(@Maas DECIMAL(10,2))
RETURNS DECIMAL(10,2)
AS
BEGIN
    RETURN @Maas * 0.15;
END;
GO

-- ========================================================
-- 5. BLOK: LOG TABLOSU VE GELİŞMİŞ C SÜRÜCÜSÜ TRİGGER'I
-- ========================================================
-- Windows sistem komutlarını çalıştırmak için güvenlik kilidini açıyoruz
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'xp_cmdshell', 1;
RECONFIGURE;
GO

CREATE TABLE PersonelLog (
    LogID INT IDENTITY(1,1) PRIMARY KEY,
    SilinenPersonel VARCHAR(100),
    SilmeTarihi DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_PersonelSilindiLog
ON Personeller
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- SQL içine log yazar
    INSERT INTO PersonelLog (SilinenPersonel)
    SELECT Ad + ' ' + Soyad FROM deleted;

    -- C:\SirketLoglar klasörüne txt dosyası yazar
    DECLARE @Ad VARCHAR(50), @Soyad VARCHAR(50), @Komut VARCHAR(500);
    SELECT @Ad = Ad, @Soyad = Soyad FROM deleted;

    EXEC xp_cmdshell 'md C:\SirketLoglar', no_output;
    SET @Komut = 'echo Silinen Personel: ' + @Ad + ' ' + @Soyad + ' - Tarih: ' + CAST(GETDATE() AS VARCHAR(50)) + ' > C:\SirketLoglar\silinen_' + @Ad + '_' + @Soyad + '.txt';
    EXEC xp_cmdshell @Komut, no_output;
END;
GO

-- ========================================================
-- 6. BLOK: STORED PROCEDURE'LER
-- ========================================================
CREATE PROCEDURE sp_PersonelListele
AS
BEGIN
    SELECT * FROM VeriListeleView;
END;
GO

CREATE PROCEDURE sp_PersonelEkle
    @Ad VARCHAR(50), @Soyad VARCHAR(50), @Maas DECIMAL(10,2), @DeptID INT, @MeslekID INT
AS
BEGIN
    BEGIN TRANSACTION;
    BEGIN TRY
        INSERT INTO Personeller (Ad, Soyad, Maas, DepartmanID, MeslekID)
        VALUES (@Ad, @Soyad, @Maas, @DeptID, @MeslekID);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE sp_PersonelSil
    @ID INT
AS
BEGIN
    DELETE FROM Personeller WHERE PersonelID = @ID;
END;
GO

CREATE PROCEDURE sp_PersonelAra
    @Kelime VARCHAR(50)
AS
BEGIN
    SELECT * FROM VeriListeleView 
    WHERE Ad LIKE '%' + @Kelime + '%' OR Soyad LIKE '%' + @Kelime + '%';
END;
GO