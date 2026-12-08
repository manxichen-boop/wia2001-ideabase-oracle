-- =============================================================
-- WIA2001 Group 11 - Ideabase Technologies Sdn Bhd
-- 04_queries.sql : complex queries grouped by user requirement
--   S = Searching, T = Tracking, R = Reporting
--   (Maintaining = the INSERT/UPDATE/DELETE in 05_dml.sql)
-- Queries marked [DEMO] are the suggested 4 for the video.
-- =============================================================
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
SET LINESIZE 250
SET PAGESIZE 100

-- =============================================================
-- SEARCHING
-- =============================================================

-- S1. Full purchase history of one customer (4-table JOIN)
SELECT c.CUST_NAME, o.ORDER_ID, o.ORDER_DATE, p.PRODUCT_NAME, p.CATEGORY,
       ol.QUANTITY, ol.SOLD_PRICE, ol.QUANTITY * ol.SOLD_PRICE AS LINE_TOTAL
FROM   CUSTOMER c
JOIN   SALES_ORDER o  ON o.CUST_ID     = c.CUST_ID
JOIN   ORDER_LINE ol  ON ol.ORDER_ID   = o.ORDER_ID
JOIN   PRODUCT p      ON p.PRODUCT_ID  = ol.PRODUCT_ID
WHERE  c.CUST_ID = 'CU001'
ORDER  BY o.ORDER_DATE, p.PRODUCT_NAME;

-- S2. [DEMO] Look up a device by serial number: owner, warranty status,
--     and every support ticket raised on it (JOIN + LEFT JOIN + CASE)
SELECT u.SERIAL_NO, p.PRODUCT_NAME, c.CUST_NAME, u.WARRANTY_END,
       CASE WHEN u.ORDER_ID IS NULL               THEN 'IN STOCK'
            WHEN u.WARRANTY_END >= TRUNC(SYSDATE) THEN 'UNDER WARRANTY'
            ELSE 'WARRANTY EXPIRED' END            AS WARRANTY_STATUS,
       t.TICKET_ID, t.OPENED_AT, t.TICKET_STATUS, t.PROBLEM_DESC
FROM   PRODUCT_UNIT u
JOIN   PRODUCT p             ON p.PRODUCT_ID = u.PRODUCT_ID
LEFT JOIN SALES_ORDER o      ON o.ORDER_ID   = u.ORDER_ID
LEFT JOIN CUSTOMER c         ON c.CUST_ID    = o.CUST_ID
LEFT JOIN SUPPORT_TICKET t   ON t.SERIAL_NO  = u.SERIAL_NO
WHERE  u.SERIAL_NO LIKE 'RK-R550%'
ORDER  BY u.SERIAL_NO, t.OPENED_AT;

-- S3. Search products by keyword with supplier and units in stock
SELECT p.PRODUCT_ID, p.PRODUCT_NAME, NVL(s.SUPPLIER_NAME, 'Ideabase (service)') AS SUPPLIER,
       p.CATEGORY, p.UNIT_PRICE, p.STOCK_QTY
FROM   PRODUCT p LEFT JOIN SUPPLIER s ON s.SUPPLIER_ID = p.SUPPLIER_ID
WHERE  UPPER(p.PRODUCT_NAME) LIKE '%ACCESS POINT%'
   OR  UPPER(p.PRODUCT_NAME) LIKE '%ROUTER%'
ORDER  BY p.UNIT_PRICE DESC;

-- S4. Staff with their supervisor and team (SELF JOIN)
SELECT s.STAFF_ID, s.STAFF_NAME, s.STAFF_ROLE, t.TEAM_NAME,
       NVL(m.STAFF_NAME, '-') AS SUPERVISOR
FROM   STAFF s
JOIN   TEAM t       ON t.TEAM_ID  = s.TEAM_ID
LEFT JOIN STAFF m   ON m.STAFF_ID = s.SUPERVISOR_ID
ORDER  BY t.TEAM_NAME, s.STAFF_ROLE, s.STAFF_NAME;

-- =============================================================
-- TRACKING
-- =============================================================

-- T1. [DEMO] Licences that expire within the next 60 days, with the
--     customer contact to call for renewal (date arithmetic + JOIN)
SELECT l.LICENCE_ID, p.PRODUCT_NAME, l.SEATS, c.CUST_NAME,
       cp.CONTACT_NAME, cp.CONTACT_PHONE, l.EXPIRY_DATE,
       l.EXPIRY_DATE - TRUNC(SYSDATE) AS DAYS_LEFT
FROM   LICENCE l
JOIN   PRODUCT p        ON p.PRODUCT_ID = l.PRODUCT_ID
JOIN   SALES_ORDER o    ON o.ORDER_ID   = l.ORDER_ID
JOIN   CUSTOMER c       ON c.CUST_ID    = o.CUST_ID
LEFT JOIN CONTACT_PERSON cp ON cp.CONTACT_ID =
         (SELECT MIN(CONTACT_ID) FROM CONTACT_PERSON x WHERE x.CUST_ID = c.CUST_ID)
WHERE  l.LIC_STATUS = 'ACTIVE'
AND    l.EXPIRY_DATE BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + 60
ORDER  BY DAYS_LEFT;

-- T2. Devices whose warranty ends within the next 120 days
SELECT u.SERIAL_NO, p.PRODUCT_NAME, c.CUST_NAME, u.WARRANTY_END,
       u.WARRANTY_END - TRUNC(SYSDATE) AS DAYS_LEFT
FROM   PRODUCT_UNIT u
JOIN   PRODUCT p     ON p.PRODUCT_ID = u.PRODUCT_ID
JOIN   SALES_ORDER o ON o.ORDER_ID   = u.ORDER_ID
JOIN   CUSTOMER c    ON c.CUST_ID    = o.CUST_ID
WHERE  u.WARRANTY_END BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + 120
ORDER  BY u.WARRANTY_END, u.SERIAL_NO;

-- T3. Open tickets with age and assigned staff (LISTAGG), most urgent first
SELECT t.TICKET_ID, c.CUST_NAME, tm.TEAM_NAME, t.PRIORITY, t.TICKET_STATUS,
       ROUND((SYSDATE - t.OPENED_AT) * 24) AS HOURS_OPEN,
       NVL(LISTAGG(s.STAFF_NAME, ', ') WITHIN GROUP (ORDER BY s.STAFF_NAME), '(unassigned)') AS ASSIGNED_TO
FROM   SUPPORT_TICKET t
JOIN   CUSTOMER c ON c.CUST_ID = t.CUST_ID
JOIN   TEAM tm    ON tm.TEAM_ID = t.TEAM_ID
LEFT JOIN TICKET_ASSIGNMENT ta ON ta.TICKET_ID = t.TICKET_ID
LEFT JOIN STAFF s              ON s.STAFF_ID   = ta.STAFF_ID
WHERE  t.TICKET_STATUS IN ('OPEN','IN_PROGRESS')
GROUP  BY t.TICKET_ID, c.CUST_NAME, tm.TEAM_NAME, t.PRIORITY, t.TICKET_STATUS, t.OPENED_AT
ORDER  BY CASE t.PRIORITY WHEN 'URGENT' THEN 1 WHEN 'HIGH' THEN 2 WHEN 'MEDIUM' THEN 3 ELSE 4 END,
          t.OPENED_AT;

-- T4. Open tickets that nobody is working on yet (NOT EXISTS)
SELECT t.TICKET_ID, t.CUST_ID, t.PRIORITY, t.OPENED_AT, t.PROBLEM_DESC
FROM   SUPPORT_TICKET t
WHERE  t.TICKET_STATUS IN ('OPEN','IN_PROGRESS')
AND    NOT EXISTS (SELECT 1 FROM TICKET_ASSIGNMENT ta WHERE ta.TICKET_ID = t.TICKET_ID);

-- T5. Where each outsourced staff is currently placed (M:N bridge)
SELECT s.STAFF_NAME, s.STAFF_ROLE, c.CUST_NAME, ct.CONTRACT_ID, ca.ASSIGN_ROLE,
       ca.ASSIGN_START, ROUND(MONTHS_BETWEEN(TRUNC(SYSDATE), ca.ASSIGN_START), 1) AS MONTHS_ON_SITE
FROM   CONTRACT_ASSIGNMENT ca
JOIN   CONTRACT ct ON ct.CONTRACT_ID = ca.CONTRACT_ID
JOIN   CUSTOMER c  ON c.CUST_ID      = ct.CUST_ID
JOIN   STAFF s     ON s.STAFF_ID     = ca.STAFF_ID
WHERE  ct.CONTRACT_TYPE = 'OUTSOURCING'
AND    ct.CONTRACT_STATUS = 'ACTIVE'
AND    ca.ASSIGN_END IS NULL
ORDER  BY c.CUST_NAME;

-- =============================================================
-- REPORTING
-- =============================================================

-- R1. Monthly sales revenue in 2026 (GROUP BY month, SUM, COUNT DISTINCT)
SELECT TO_CHAR(o.ORDER_DATE, 'YYYY-MM')         AS SALES_MONTH,
       COUNT(DISTINCT o.ORDER_ID)               AS ORDERS,
       SUM(ol.QUANTITY * ol.SOLD_PRICE)         AS REVENUE_RM
FROM   SALES_ORDER o
JOIN   ORDER_LINE ol ON ol.ORDER_ID = o.ORDER_ID
WHERE  o.ORDER_STATUS <> 'CANCELLED'
AND    o.ORDER_DATE >= DATE '2026-01-01' AND o.ORDER_DATE < DATE '2027-01-01'
GROUP  BY TO_CHAR(o.ORDER_DATE, 'YYYY-MM')
ORDER  BY SALES_MONTH;

-- R2. Revenue by product category and supplier (ROLLUP gives subtotals)
SELECT NVL(p.CATEGORY, '== ALL ==')                     AS CATEGORY,
       NVL(s.SUPPLIER_NAME, CASE WHEN GROUPING(s.SUPPLIER_NAME) = 1
                                 THEN '-- subtotal --' ELSE 'Ideabase (service)' END) AS SUPPLIER,
       SUM(ol.QUANTITY)                                 AS UNITS_SOLD,
       SUM(ol.QUANTITY * ol.SOLD_PRICE)                 AS REVENUE_RM
FROM   ORDER_LINE ol
JOIN   PRODUCT p       ON p.PRODUCT_ID  = ol.PRODUCT_ID
LEFT JOIN SUPPLIER s   ON s.SUPPLIER_ID = p.SUPPLIER_ID
GROUP  BY ROLLUP (p.CATEGORY, s.SUPPLIER_NAME)
ORDER  BY p.CATEGORY, s.SUPPLIER_NAME;

-- R3. Top 5 best-selling products by revenue (FETCH FIRST, Oracle 12c+)
SELECT p.PRODUCT_NAME, SUM(ol.QUANTITY) AS UNITS, SUM(ol.QUANTITY * ol.SOLD_PRICE) AS REVENUE_RM
FROM   ORDER_LINE ol JOIN PRODUCT p ON p.PRODUCT_ID = ol.PRODUCT_ID
GROUP  BY p.PRODUCT_NAME
ORDER  BY REVENUE_RM DESC
FETCH FIRST 5 ROWS ONLY;

-- R4. [DEMO] Sales staff performance: quotations made, accepted,
--     conversion rate and revenue (correlated scalar subqueries)
SELECT s.STAFF_NAME,
       (SELECT COUNT(*) FROM QUOTATION q WHERE q.STAFF_ID = s.STAFF_ID)                AS QUOTES,
       (SELECT COUNT(*) FROM QUOTATION q WHERE q.STAFF_ID = s.STAFF_ID
                                          AND q.QUOTE_STATUS = 'ACCEPTED')             AS ACCEPTED,
       ROUND(100 * (SELECT COUNT(*) FROM QUOTATION q WHERE q.STAFF_ID = s.STAFF_ID
                                                    AND q.QUOTE_STATUS = 'ACCEPTED')
                 / NULLIF((SELECT COUNT(*) FROM QUOTATION q WHERE q.STAFF_ID = s.STAFF_ID), 0), 1)
                                                                                       AS CONVERSION_PCT,
       (SELECT NVL(SUM(ol.QUANTITY * ol.SOLD_PRICE), 0)
        FROM   SALES_ORDER o JOIN ORDER_LINE ol ON ol.ORDER_ID = o.ORDER_ID
        WHERE  o.STAFF_ID = s.STAFF_ID AND o.ORDER_STATUS <> 'CANCELLED')              AS REVENUE_RM
FROM   STAFF s
WHERE  s.STAFF_ROLE = 'SALES'
ORDER  BY REVENUE_RM DESC;

-- R5. Technician / engineer workload: tickets handled and hours,
--     only staff with more than 2 tickets (GROUP BY + HAVING)
SELECT s.STAFF_NAME, s.STAFF_ROLE, tm.TEAM_NAME,
       COUNT(ta.TICKET_ID)         AS TICKETS,
       SUM(ta.HOURS_SPENT)         AS TOTAL_HOURS,
       ROUND(AVG(ta.HOURS_SPENT),1) AS AVG_HOURS_PER_TICKET
FROM   STAFF s
JOIN   TEAM tm              ON tm.TEAM_ID  = s.TEAM_ID
JOIN   TICKET_ASSIGNMENT ta ON ta.STAFF_ID = s.STAFF_ID
GROUP  BY s.STAFF_NAME, s.STAFF_ROLE, tm.TEAM_NAME
HAVING COUNT(ta.TICKET_ID) > 2
ORDER  BY TOTAL_HOURS DESC;

-- R6. [DEMO] Outstanding and overdue invoices (VIEW + JOIN + CASE)
SELECT v.INVOICE_ID, c.CUST_NAME, v.DUE_DATE, v.TOTAL_AMOUNT, v.PAID_AMOUNT, v.BALANCE,
       CASE WHEN v.DUE_DATE < TRUNC(SYSDATE) THEN TRUNC(SYSDATE) - v.DUE_DATE ELSE 0 END AS DAYS_OVERDUE,
       CASE WHEN v.DUE_DATE < TRUNC(SYSDATE) THEN 'OVERDUE' ELSE 'NOT DUE YET' END        AS STATUS
FROM   V_INVOICE_SUMMARY v
JOIN   CUSTOMER c ON c.CUST_ID = v.CUST_ID
WHERE  v.BALANCE > 0
ORDER  BY DAYS_OVERDUE DESC;

-- R7. Average ticket resolution time per team and priority
SELECT tm.TEAM_NAME, t.PRIORITY, COUNT(*) AS CLOSED_TICKETS,
       ROUND(AVG((t.CLOSED_AT - t.OPENED_AT) * 24), 1) AS AVG_HOURS_TO_CLOSE
FROM   SUPPORT_TICKET t JOIN TEAM tm ON tm.TEAM_ID = t.TEAM_ID
WHERE  t.CLOSED_AT IS NOT NULL
GROUP  BY tm.TEAM_NAME, t.PRIORITY
ORDER  BY tm.TEAM_NAME, AVG_HOURS_TO_CLOSE DESC;

-- R8. Monthly recurring revenue from active contracts, by type
SELECT ct.CONTRACT_TYPE, COUNT(*) AS ACTIVE_CONTRACTS,
       SUM(ct.MONTHLY_FEE)        AS MONTHLY_REVENUE_RM,
       SUM(ct.MONTHLY_FEE) * 12   AS YEARLY_VALUE_RM
FROM   CONTRACT ct
WHERE  ct.CONTRACT_STATUS = 'ACTIVE'
GROUP  BY ct.CONTRACT_TYPE;

-- =============================================================
-- NESTED / SET QUERIES
-- =============================================================

-- N1. Customers who spent more than the average customer (nested subquery in HAVING)
SELECT c.CUST_NAME, SUM(ol.QUANTITY * ol.SOLD_PRICE) AS TOTAL_SPENT_RM
FROM   CUSTOMER c
JOIN   SALES_ORDER o ON o.CUST_ID  = c.CUST_ID
JOIN   ORDER_LINE ol ON ol.ORDER_ID = o.ORDER_ID
GROUP  BY c.CUST_NAME
HAVING SUM(ol.QUANTITY * ol.SOLD_PRICE) >
       (SELECT AVG(cust_total) FROM
          (SELECT SUM(ol2.QUANTITY * ol2.SOLD_PRICE) AS cust_total
           FROM   SALES_ORDER o2 JOIN ORDER_LINE ol2 ON ol2.ORDER_ID = o2.ORDER_ID
           GROUP  BY o2.CUST_ID))
ORDER  BY TOTAL_SPENT_RM DESC;

-- N2. Products that have never been sold (NOT IN subquery)
SELECT PRODUCT_ID, PRODUCT_NAME, CATEGORY, STOCK_QTY
FROM   PRODUCT
WHERE  PRODUCT_ID NOT IN (SELECT DISTINCT PRODUCT_ID FROM ORDER_LINE);

-- N3. Registered customers with no order yet (LEFT JOIN ... IS NULL)
SELECT c.CUST_ID, c.CUST_NAME, c.REG_DATE
FROM   CUSTOMER c LEFT JOIN SALES_ORDER o ON o.CUST_ID = c.CUST_ID
WHERE  o.ORDER_ID IS NULL;

-- N4. Customers to follow up this week: those with an active maintenance
--     contract, or with an open ticket (UNION of two subquery results)
SELECT c.CUST_NAME, 'Has active maintenance contract' AS REASON
FROM   CUSTOMER c
WHERE  c.CUST_ID IN (SELECT CUST_ID FROM CONTRACT
                     WHERE CONTRACT_TYPE = 'MAINTENANCE' AND CONTRACT_STATUS = 'ACTIVE')
UNION
SELECT c.CUST_NAME, 'Has an open ticket'
FROM   CUSTOMER c
WHERE  EXISTS (SELECT 1 FROM SUPPORT_TICKET t
               WHERE t.CUST_ID = c.CUST_ID AND t.TICKET_STATUS IN ('OPEN','IN_PROGRESS'))
ORDER  BY 1, 2;

-- N5. Highest-value order of each customer (correlated subquery)
SELECT c.CUST_NAME, o.ORDER_ID, o.ORDER_DATE, x.ORDER_TOTAL
FROM   CUSTOMER c
JOIN   SALES_ORDER o ON o.CUST_ID = c.CUST_ID
JOIN  (SELECT ORDER_ID, SUM(QUANTITY * SOLD_PRICE) AS ORDER_TOTAL
       FROM ORDER_LINE GROUP BY ORDER_ID) x ON x.ORDER_ID = o.ORDER_ID
WHERE  x.ORDER_TOTAL = (SELECT MAX(SUM(ol.QUANTITY * ol.SOLD_PRICE))
                        FROM   SALES_ORDER o2 JOIN ORDER_LINE ol ON ol.ORDER_ID = o2.ORDER_ID
                        WHERE  o2.CUST_ID = c.CUST_ID
                        GROUP  BY o2.ORDER_ID)
ORDER  BY x.ORDER_TOTAL DESC;
