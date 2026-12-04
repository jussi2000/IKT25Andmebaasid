
--A--

SET NOCOUNT ON;
IF SCHEMA_ID(N'IndexLab') IS NULL EXEC(N'CREATE SCHEMA IndexLab');
IF OBJECT_ID(N'IndexLab.TicketEvent', N'U') IS NOT NULL DROP TABLE IndexLab.TicketEvent;
IF OBJECT_ID(N'IndexLab.Ticket', N'U') IS NOT NULL DROP TABLE IndexLab.Ticket;
CREATE TABLE IndexLab.Ticket
(TicketId bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_Ticket PRIMARY KEY CLUSTERED,
 TenantId int NOT NULL, Status varchar(12) NOT NULL, Priority tinyint NOT NULL,
 CreatedAt datetime2(3) NOT NULL, AssigneeId bigint NULL, Subject nvarchar(200) NOT NULL);
CREATE TABLE IndexLab.TicketEvent
(EventId bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketEvent PRIMARY KEY CLUSTERED,
 TicketId bigint NOT NULL, EventAt datetime2(3) NOT NULL, Kind varchar(16) NOT NULL,
 Body nvarchar(max) NULL,
 CONSTRAINT FK_TicketEvent_Ticket FOREIGN KEY(TicketId) REFERENCES IndexLab.Ticket(TicketId));
;WITH N AS
(SELECT TOP (40000) ROW_NUMBER() OVER(ORDER BY (SELECT NULL)) AS n
 FROM sys.all_objects a CROSS JOIN sys.all_objects b)
INSERT IndexLab.Ticket(TenantId,Status,Priority,CreatedAt,AssigneeId,Subject)
SELECT CASE WHEN n%4=0 THEN 1 ELSE 2+(n%49) END,
 CASE WHEN n%10<4 THEN 'Open' WHEN n%10<8 THEN 'Closed' ELSE 'Pending' END,
 CONVERT(tinyint,n%5), DATEADD(second,-CONVERT(int,n%31536000),CONVERT(datetime2(3),'2025-01-01')),
 CASE WHEN n%7=0 THEN NULL ELSE n%900+1 END, CONCAT(N'Pilet ',n)
FROM N;
INSERT IndexLab.TicketEvent(TicketId,EventAt,Kind,Body)
SELECT t.TicketId, DATEADD(minute,(v.n/2)*7,t.CreatedAt),
 CASE v.n%4 WHEN 0 THEN 'Comment' WHEN 1 THEN 'Status' WHEN 2 THEN 'Assign' ELSE 'System' END,
 REPLICATE(CONVERT(nvarchar(max),N'x'),100)
FROM IndexLab.Ticket t CROSS JOIN (VALUES(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) v(n)
WHERE v.n <= 1+(t.TicketId%12);
CREATE INDEX IX_Ticket_Tenant_Created ON IndexLab.Ticket(TenantId,CreatedAt)
 INCLUDE(Status,Priority);
CREATE INDEX IX_Ticket_Tenant_Status_Created ON IndexLab.Ticket(TenantId,Status,CreatedAt)
 INCLUDE(Priority);



SELECT COUNT(*) AS TicketCount
FROM IndexLab.Ticket;

SELECT COUNT(*) AS TicketEventCount
FROM IndexLab.TicketEvent;



--1.1--
DECLARE @TenantId int = 1;

DECLARE @HasCursor bit = 0;

DECLARE @LastPriority tinyint = NULL;
DECLARE @LastCreatedAt datetime2(3) = NULL;
DECLARE @LastTicketId bigint = NULL;

-- Nõutav katseprotokoll--
SET STATISTICS IO ON;
SET STATISTICS TIME ON;


SELECT TOP (40)
    TicketId,
    Priority,
    CreatedAt,
    Subject
FROM IndexLab.Ticket
WHERE TenantId = @TenantId
  AND Status = 'Open'
  AND
  (
      @HasCursor = 0
      OR Priority < @LastPriority
      OR
      (
          Priority = @LastPriority
          AND CreatedAt < @LastCreatedAt
      )
      OR
      (
          Priority = @LastPriority
          AND CreatedAt = @LastCreatedAt
          AND TicketId < @LastTicketId
      )
  )
ORDER BY
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC;




--1.2--
--A--
CREATE INDEX IX_Ticket_Tenant_Open_Priority
ON IndexLab.Ticket
(
    TenantId,
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC
)
WHERE Status = 'Open';

SELECT TOP 1000
    TenantId, 
    Priority, 
    CreatedAt, 
    TicketId
FROM IndexLab.Ticket WITH (INDEX(IX_Ticket_Tenant_Open_Priority))
WHERE Status = 'Open';


--1.3--
CREATE OR ALTER PROCEDURE IndexLab.GetTickets
    @TenantId int,
    @Status varchar(12),
    @HasCursor bit = 0,
    @LastPriority tinyint = NULL,
    @LastCreatedAt datetime2(3) = NULL,
    @LastTicketId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (40)
        TicketId,
        Priority,
        CreatedAt,
        Subject
    FROM IndexLab.Ticket
    WHERE TenantId = @TenantId
      AND Status = @Status
      AND
      (
          @HasCursor = 0
          OR Priority < @LastPriority
          OR
          (
              Priority = @LastPriority
              AND CreatedAt < @LastCreatedAt
          )
          OR
          (
              Priority = @LastPriority
              AND CreatedAt = @LastCreatedAt
              AND TicketId < @LastTicketId
          )
      )
    ORDER BY
        Priority DESC,
        CreatedAt DESC,
        TicketId DESC
    OPTION (RECOMPILE);
END;

EXEC IndexLab.GetTickets
    @TenantId = 1,
    @Status = 'Open';


--1.4--
--1--
DECLARE @TenantId int = 1;
DECLARE @PageNumber int = 1;

SELECT
    TicketId,
    Priority,
    CreatedAt,
    Subject
FROM IndexLab.Ticket
WHERE TenantId = @TenantId
  AND Status = 'Open'
ORDER BY
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC
OFFSET (@PageNumber - 1) * 40 ROWS
FETCH NEXT 40 ROWS ONLY;

--10--
DECLARE @TenantId int = 1;
DECLARE @PageNumber int = 10;

SELECT
    TicketId,
    Priority,
    CreatedAt,
    Subject
FROM IndexLab.Ticket
WHERE TenantId = @TenantId
  AND Status = 'Open'
ORDER BY
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC
OFFSET (@PageNumber - 1) * 40 ROWS
FETCH NEXT 40 ROWS ONLY;

--200--
DECLARE @TenantId int = 1;
DECLARE @PageNumber int = 200;
DECLARE @PageSize int = 10;

SELECT
    TicketId,
    Priority,
    CreatedAt,
    Subject
FROM IndexLab.Ticket
WHERE TenantId = @TenantId
  AND Status = 'Open'
ORDER BY
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC
OFFSET (@PageNumber - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY;

--3.1--
-- A-päringu indeks on loodud juba 1.2 osas.

-- 3.2 Ennem muudatust--

DROP INDEX IF EXISTS IX_Ticket_Tenant_Open_Priority
ON IndexLab.Ticket;

CREATE NONCLUSTERED INDEX IX_Ticket_Tenant_Open_Priority
ON IndexLab.Ticket
(
    TenantId,
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC
)
WHERE Status = 'Open';

SELECT
    i.name AS IndexName,
    SUM(ps.row_count) AS TicketRows,
    SUM(ps.used_page_count) AS UsedPages,
    SUM(ps.used_page_count) * 8 AS UsedKB
FROM sys.indexes AS i
JOIN sys.dm_db_partition_stats AS ps
    ON i.object_id = ps.object_id
    AND i.index_id = ps.index_id
WHERE i.object_id = OBJECT_ID('IndexLab.Ticket')
  AND i.name = 'IX_Ticket_Tenant_Open_Priority'
GROUP BY i.name;


-- 3.2 Pärast muudatust--
DROP INDEX IF EXISTS IX_Ticket_Tenant_Open_Priority
ON IndexLab.Ticket;

CREATE NONCLUSTERED INDEX IX_Ticket_Tenant_Open_Priority
ON IndexLab.Ticket
(
    TenantId,
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC
)
INCLUDE (Subject)
WHERE Status = 'Open';

SELECT
    i.name AS IndexName,
    SUM(ps.row_count) AS TicketRows,
    SUM(ps.used_page_count) AS UsedPages,
    SUM(ps.used_page_count) * 8 AS UsedKB
FROM sys.indexes AS i
JOIN sys.dm_db_partition_stats AS ps
    ON i.object_id = ps.object_id
    AND i.index_id = ps.index_id
WHERE i.object_id = OBJECT_ID('IndexLab.Ticket')
  AND i.name = 'IX_Ticket_Tenant_Open_Priority'
GROUP BY i.name;


--3.4--

CREATE OR ALTER PROCEDURE IndexLab.GetTickets_Cached
    @TenantId int
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (40)
        TicketId,
        Priority,
        CreatedAt,
        Subject
    FROM IndexLab.Ticket
    WHERE TenantId = @TenantId
      AND Status = 'Open'
    ORDER BY Priority DESC, CreatedAt DESC, TicketId DESC;
END;
GO


CREATE OR ALTER PROCEDURE IndexLab.GetTickets_Unknown
    @TenantId int
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (40)
        TicketId,
        Priority,
        CreatedAt,
        Subject
    FROM IndexLab.Ticket
    WHERE TenantId = @TenantId
      AND Status = 'Open'
    ORDER BY Priority DESC, CreatedAt DESC, TicketId DESC
    OPTION (OPTIMIZE FOR (@TenantId UNKNOWN));
END;
GO

-- Mõõtmine

SET STATISTICS IO ON;
SET STATISTICS TIME ON;


EXEC IndexLab.GetTickets_Cached @TenantId = 1;
EXEC IndexLab.GetTickets_Cached @TenantId = 37;

EXEC sp_recompile N'IndexLab.GetTickets_Cached';

EXEC IndexLab.GetTickets_Cached @TenantId = 37;
EXEC IndexLab.GetTickets_Cached @TenantId = 1;


EXEC IndexLab.GetTickets_Unknown @TenantId = 1;
EXEC IndexLab.GetTickets_Unknown @TenantId = 37;


SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

--3.5--

SELECT
    qs.query_hash AS QueryID,
    qs.plan_handle AS PlanID,
    qs.execution_count AS KordusteArv,
    qs.total_elapsed_time / qs.execution_count / 1000.0 AS KeskmineAeg_ms,
    qs.max_elapsed_time / 1000.0 AS MaksimaalneAeg_ms,
    qs.total_worker_time / qs.execution_count / 1000.0 AS KeskmineCPU_ms,
    qs.total_logical_reads / qs.execution_count AS KeskmisedLoogilisedLugemised,
    qs.total_logical_reads AS LoogilisedLugemisedKokku,
    qs.last_execution_time AS ViimaneKäivitus
FROM sys.dm_exec_query_stats AS qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) AS st
WHERE st.dbid = DB_ID()
  AND
  (
      st.text LIKE '%GetTickets_Cached%'
      OR st.text LIKE '%GetTickets_Unknown%'
  )
ORDER BY KeskmisedLoogilisedLugemised DESC;
