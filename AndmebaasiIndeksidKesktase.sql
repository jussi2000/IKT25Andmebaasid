DROP TABLE IF EXISTS dbo.Muuk;
GO
CREATE TABLE dbo.Muuk (
    id int IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
    klient_id int NOT NULL,
    kuupaev date NOT NULL,
    staatus varchar(20) NOT NULL,
    piirkond char(2) NOT NULL,
    summa decimal(10,2) NOT NULL
);
GO
;WITH N AS (
    SELECT TOP (10000000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.Muuk (klient_id, kuupaev, staatus, piirkond, summa)
SELECT
    CONVERT(int, n % 1000) + 1,
    DATEADD(day, CONVERT(int, n % 1095), CONVERT(date, '20230101')),
    CASE n % 3 WHEN 0 THEN 'saadetud'
               WHEN 1 THEN 'ootel' ELSE 'tagastatud' END,
    CASE n % 5 WHEN 0 THEN 'EE' WHEN 1 THEN 'LV'
               WHEN 2 THEN 'FI' WHEN 3 THEN 'SE' ELSE 'NO' END,
    CONVERT(decimal(10,2), ((n * 37) % 50000) / 100.0)
FROM N;


SELECT COUNT(*) AS ridade_arv FROM dbo.Muuk;


IF OBJECT_ID(N'dbo.Muuk', N'U') IS NOT NULL
BEGIN
    DROP INDEX IF EXISTS IX_Muuk_Klient_Kuupaev ON dbo.Muuk;
    DROP INDEX IF EXISTS IX_Muuk_Staatus_Piirkond_Kuupaev ON dbo.Muuk;
END;
GO


CREATE NONCLUSTERED INDEX IX_Muuk_Klient_Kuupaev
ON dbo.Muuk (klient_id ASC, kuupaev DESC)
INCLUDE (summa);


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- Päring A: ühe kliendi müügid kuupäevavahemikus
SELECT id, klient_id, kuupaev, summa
FROM dbo.Muuk
WHERE klient_id = 42
  AND kuupaev >= '20250101'
  AND kuupaev <  '20260101'
ORDER BY kuupaev DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
