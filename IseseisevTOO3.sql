
--C--

-- 2.4 --

DECLARE @TenantId int = 1;
DECLARE @Day date = '2026-12-03';

SELECT
    TicketId,
    TenantId,
    CreatedAt,
    Status,
    Priority
FROM IndexLab.Ticket
WHERE TenantId = @TenantId
  AND CreatedAt >= @Day
  AND CreatedAt < DATEADD(day, 1, @Day);


DECLARE @TenantId int = 1;
DECLARE @Day date = '2026-12-03';

-- 2.5 Päring ilma Status-ita
SELECT
    TicketId,
    CreatedAt,
    Priority
FROM IndexLab.Ticket
WHERE TenantId = @TenantId
  AND CreatedAt >= @Day
  AND CreatedAt < DATEADD(day, 1, @Day);


-- 2.5 Päring Status-iga
SELECT
    TicketId,
    CreatedAt,
    Priority
FROM IndexLab.Ticket
WHERE TenantId = @TenantId
  AND Status = 'Open'
  AND CreatedAt >= @Day
  AND CreatedAt < DATEADD(day, 1, @Day);


-- 2.6 Indeksi kasutuse kontroll --

SELECT
    i.name AS IndexName,
    s.user_seeks,
    s.user_scans,
    s.user_lookups,
    s.user_updates,
    s.last_user_seek,
    s.last_user_scan,
    s.last_user_lookup
FROM sys.indexes AS i
LEFT JOIN sys.dm_db_index_usage_stats AS s
    ON s.object_id = i.object_id
   AND s.index_id = i.index_id
   AND s.database_id = DB_ID()
WHERE i.object_id = OBJECT_ID('IndexLab.Ticket')
  AND i.name = 'IX_Ticket_Tenant_Status_Created';