-- =============================================================
-- WIA2001 Group 11 - Ideabase Technologies Sdn Bhd
-- 01_drop.sql : remove all objects so the scripts can be re-run
-- Child tables first; CASCADE CONSTRAINTS handles any FK left.
-- Errors for "table does not exist" (ORA-00942) are ignored,
-- so this works on Oracle 11g/12c/19c/21c/23ai.
-- =============================================================
BEGIN
  FOR t IN (SELECT column_value AS tname FROM TABLE(sys.odcivarchar2list(
      'TICKET_ASSIGNMENT','SUPPORT_TICKET','CONTRACT_ASSIGNMENT','CONTRACT',
      'PAYMENT','INVOICE','LICENCE','PRODUCT_UNIT','ORDER_LINE','SALES_ORDER',
      'QUOTATION_LINE','QUOTATION','PRODUCT','SUPPLIER','STAFF','TEAM',
      'CONTACT_PERSON','CUSTOMER')))
  LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP TABLE ' || t.tname || ' CASCADE CONSTRAINTS PURGE';
    EXCEPTION WHEN OTHERS THEN
      IF SQLCODE != -942 THEN RAISE; END IF;
    END;
  END LOOP;
END;
/
BEGIN
  EXECUTE IMMEDIATE 'DROP VIEW V_INVOICE_SUMMARY';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -942 THEN RAISE; END IF;
END;
/
