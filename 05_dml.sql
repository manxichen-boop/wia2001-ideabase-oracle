-- =============================================================
-- WIA2001 Group 11 - Ideabase Technologies Sdn Bhd
-- 05_dml.sql : UPDATE / DELETE / INSERT examples that follow
--              real Ideabase workflows. Each change has a SELECT
--              before and after it (take screenshots for the report).
-- =============================================================
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';

-- -------------------------------------------------------------
-- DML 1 (INSERT + UPDATE): customer accepts pending quotation QT0009,
--        sales turns it into a sales order with the same lines.
-- -------------------------------------------------------------
SELECT QUOTE_ID, CUST_ID, QUOTE_STATUS FROM QUOTATION WHERE QUOTE_ID = 'QT0009';

UPDATE QUOTATION SET QUOTE_STATUS = 'ACCEPTED' WHERE QUOTE_ID = 'QT0009';

INSERT INTO SALES_ORDER (ORDER_ID, CUST_ID, STAFF_ID, QUOTE_ID, ORDER_DATE, ORDER_STATUS)
SELECT 'SO0012', CUST_ID, STAFF_ID, QUOTE_ID, TRUNC(SYSDATE), 'OPEN'
FROM   QUOTATION WHERE QUOTE_ID = 'QT0009';

-- copy quotation lines into order lines (INSERT ... SELECT), applying the discount
INSERT INTO ORDER_LINE (ORDER_ID, PRODUCT_ID, QUANTITY, SOLD_PRICE)
SELECT 'SO0012', PRODUCT_ID, QUANTITY, ROUND(QUOTED_PRICE * (1 - DISCOUNT_PCT/100), 2)
FROM   QUOTATION_LINE WHERE QUOTE_ID = 'QT0009';

SELECT q.QUOTE_ID, q.QUOTE_STATUS, o.ORDER_ID, ol.PRODUCT_ID, ol.QUANTITY, ol.SOLD_PRICE
FROM   QUOTATION q JOIN SALES_ORDER o ON o.QUOTE_ID = q.QUOTE_ID
       JOIN ORDER_LINE ol ON ol.ORDER_ID = o.ORDER_ID
WHERE  q.QUOTE_ID = 'QT0009';

-- -------------------------------------------------------------
-- DML 2 (UPDATE with subquery): order SO0008 is delivered,
--        so reduce stock of every hardware item on it.
-- -------------------------------------------------------------
SELECT PRODUCT_ID, PRODUCT_NAME, STOCK_QTY FROM PRODUCT
WHERE  PRODUCT_ID IN (SELECT PRODUCT_ID FROM ORDER_LINE WHERE ORDER_ID = 'SO0008');

UPDATE PRODUCT p
SET    p.STOCK_QTY = p.STOCK_QTY - (SELECT ol.QUANTITY FROM ORDER_LINE ol
                                    WHERE ol.ORDER_ID = 'SO0008' AND ol.PRODUCT_ID = p.PRODUCT_ID)
WHERE  p.CATEGORY = 'HARDWARE'
AND    p.PRODUCT_ID IN (SELECT PRODUCT_ID FROM ORDER_LINE WHERE ORDER_ID = 'SO0008');

UPDATE SALES_ORDER SET ORDER_STATUS = 'DELIVERED' WHERE ORDER_ID = 'SO0008';

SELECT PRODUCT_ID, PRODUCT_NAME, STOCK_QTY FROM PRODUCT
WHERE  PRODUCT_ID IN (SELECT PRODUCT_ID FROM ORDER_LINE WHERE ORDER_ID = 'SO0008');

-- -------------------------------------------------------------
-- DML 3 (UPDATE): supplier raises Ruckus prices by 5%
-- -------------------------------------------------------------
SELECT PRODUCT_ID, PRODUCT_NAME, UNIT_PRICE FROM PRODUCT WHERE SUPPLIER_ID = 'SP01';

UPDATE PRODUCT SET UNIT_PRICE = ROUND(UNIT_PRICE * 1.05, 2) WHERE SUPPLIER_ID = 'SP01';

SELECT PRODUCT_ID, PRODUCT_NAME, UNIT_PRICE FROM PRODUCT WHERE SUPPLIER_ID = 'SP01';

-- -------------------------------------------------------------
-- DML 4 (DELETE + INSERT on bridge table): TK00014 was given to the
--        wrong technician; remove that assignment and assign two others.
-- -------------------------------------------------------------
SELECT * FROM TICKET_ASSIGNMENT WHERE TICKET_ID = 'TK00014';

DELETE FROM TICKET_ASSIGNMENT WHERE TICKET_ID = 'TK00014' AND STAFF_ID = 'ST006';
INSERT INTO TICKET_ASSIGNMENT VALUES ('TK00014','ST007',TRUNC(SYSDATE),2.5);
INSERT INTO TICKET_ASSIGNMENT VALUES ('TK00014','ST012',TRUNC(SYSDATE),1.0);

SELECT * FROM TICKET_ASSIGNMENT WHERE TICKET_ID = 'TK00014';

-- -------------------------------------------------------------
-- DML 5 (UPDATE): close ticket TK00014 once fixed
-- -------------------------------------------------------------
UPDATE SUPPORT_TICKET
SET    TICKET_STATUS = 'RESOLVED',
       CLOSED_AT     = SYSDATE
WHERE  TICKET_ID = 'TK00014';

SELECT TICKET_ID, TICKET_STATUS, OPENED_AT, CLOSED_AT FROM SUPPORT_TICKET WHERE TICKET_ID = 'TK00014';

-- -------------------------------------------------------------
-- DML 6 (UPDATE, date logic): housekeeping - mark every licence whose
--        expiry date has passed as EXPIRED.
-- -------------------------------------------------------------
SELECT LICENCE_ID, EXPIRY_DATE, LIC_STATUS FROM LICENCE ORDER BY EXPIRY_DATE;

UPDATE LICENCE SET LIC_STATUS = 'EXPIRED'
WHERE  EXPIRY_DATE < TRUNC(SYSDATE) AND LIC_STATUS = 'ACTIVE';

SELECT LICENCE_ID, EXPIRY_DATE, LIC_STATUS FROM LICENCE ORDER BY EXPIRY_DATE;

-- -------------------------------------------------------------
-- DML 7 (DELETE with ON DELETE CASCADE): remove rejected quotation QT0003;
--        its QUOTATION_LINE rows are deleted automatically.
-- -------------------------------------------------------------
SELECT COUNT(*) AS QT0003_LINES FROM QUOTATION_LINE WHERE QUOTE_ID = 'QT0003';

DELETE FROM QUOTATION WHERE QUOTE_ID = 'QT0003' AND QUOTE_STATUS = 'REJECTED';

SELECT COUNT(*) AS QT0003_LINES FROM QUOTATION_LINE WHERE QUOTE_ID = 'QT0003';

-- -------------------------------------------------------------
-- DML 8 (INSERT): customer pays the rest of invoice IV0007
-- -------------------------------------------------------------
SELECT INVOICE_ID, TOTAL_AMOUNT, PAID_AMOUNT, BALANCE FROM V_INVOICE_SUMMARY WHERE INVOICE_ID = 'IV0007';

INSERT INTO PAYMENT (PAYMENT_ID, INVOICE_ID, PAY_DATE, AMOUNT, PAY_METHOD)
SELECT 'PY0011', INVOICE_ID, TRUNC(SYSDATE), BALANCE, 'BANK_TRANSFER'
FROM   V_INVOICE_SUMMARY WHERE INVOICE_ID = 'IV0007';

SELECT INVOICE_ID, TOTAL_AMOUNT, PAID_AMOUNT, BALANCE FROM V_INVOICE_SUMMARY WHERE INVOICE_ID = 'IV0007';

COMMIT;
