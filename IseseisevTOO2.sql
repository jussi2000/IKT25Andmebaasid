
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

--3.3--