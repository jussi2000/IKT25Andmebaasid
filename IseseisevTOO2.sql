
--B--

CREATE INDEX IX_Ticket_Tenant_Status_Priority
ON IndexLab.Ticket
(
    TenantId,
    Status,
    Priority DESC,
    CreatedAt DESC,
    TicketId DESC
);

SELECT TOP 1000
    TenantId, 
    Status, 
    Priority, 
    CreatedAt, 
    TicketId
FROM IndexLab.Ticket WITH (INDEX(IX_Ticket_Tenant_Status_Priority));


--2.1 OUTER APPLY--


SELECT
    T.TicketId,
    E.EventAt,
    E.Kind
FROM IndexLab.Ticket AS T
OUTER APPLY
(
    SELECT TOP (1)
        E.EventAt,
        E.Kind
    FROM IndexLab.TicketEvent AS E
    WHERE E.TicketId = T.TicketId
    ORDER BY
        E.EventAt DESC,
        E.EventId DESC
) AS E;


--2.1 ROW_NUMBER--

WITH RankedEvents AS
(
    SELECT
        E.TicketId,
        E.EventAt,
        E.Kind,
        ROW_NUMBER() OVER
        (
            PARTITION BY E.TicketId
            ORDER BY
                E.EventAt DESC,
                E.EventId DESC
        ) AS rn
    FROM IndexLab.TicketEvent AS E
)
SELECT
    T.TicketId,
    E.EventAt,
    E.Kind
FROM IndexLab.Ticket AS T
LEFT JOIN RankedEvents AS E
    ON E.TicketId = T.TicketId
   AND E.rn = 1;

--2.2 Event indeks--

CREATE NONCLUSTERED INDEX
    IX_Event_TicketId_EventAt_EventId
ON IndexLab.TicketEvent
(
    TicketId ASC,
    EventAt DESC,
    EventId DESC
)
INCLUDE (Kind);

--2.3--

SELECT
    TicketId,
    EventAt,
    COUNT(*) AS EventCount
FROM IndexLab.TicketEvent
GROUP BY
    TicketId,
    EventAt
HAVING COUNT(*) > 1
ORDER BY
    TicketId,
    EventAt;

--2.3 Palju sündmusi omavad piletid--

SELECT
    TicketId,
    COUNT(*) AS EventCount
FROM IndexLab.TicketEvent
GROUP BY TicketId
ORDER BY EventCount DESC;

--3.1--
CREATE NONCLUSTERED INDEX IX_TicketEvent_Ticket_EventAt
ON IndexLab.TicketEvent
(
    TicketId,
    EventAt DESC,
    EventId DESC
)
INCLUDE (Kind);

--3.4--

USE IndexLab;
GO

SELECT name, compatibility_level
FROM sys.databases
WHERE name = 'IndexLab';
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

DECLARE @TenantId INT = 1;
DECLARE @i INT = 0;

--3 kordust--
WHILE @i < 3
BEGIN
    SELECT TOP (100)
        TicketId,
        TenantId,
        Priority,
        CreatedAt,
        Subject
    FROM IndexLab.Ticket
    WHERE TenantId = @TenantId
      AND Status = 'Open'
    ORDER BY
        Priority DESC,
        CreatedAt DESC,
        TicketId DESC;

    SET @i = @i + 1;
END;

--10 kordust--
SET @i = 0;

WHILE @i < 10
BEGIN
    SELECT TOP (100)
        TicketId,
        TenantId,
        Priority,
        CreatedAt,
        Subject
    FROM IndexLab.Ticket
    WHERE TenantId = @TenantId
      AND Status = 'Open'
    ORDER BY
        Priority DESC,
        CreatedAt DESC,
        TicketId DESC;

    SET @i = @i + 1;
END;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO