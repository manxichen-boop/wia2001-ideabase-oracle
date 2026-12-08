# WIA2001 Group 11: Ideabase Oracle Database

This is the Oracle implementation for Assignment 2: 18 tables, sample data, DML, queries and tests. It has been run from scratch twice on Oracle Database 23ai Free with no unexpected errors.

## Files and run order

| File | Contents |
|---|---|
| `01_drop.sql` | Drops all tables and views so the scripts can be re-run |
| `02_create.sql` | DDL: 18 tables (PK, FK, UNIQUE, CHECK, NOT NULL, DEFAULT), ALTER TABLE examples, 3 indexes, 1 view `V_INVOICE_SUMMARY` |
| `03_insert.sql` | Sample data (about 260 rows; customers and staff are fictional) |
| `04_queries.sql` | 22 queries grouped by user requirement: Searching, Tracking, Reporting, Nested |
| `05_dml.sql` | 8 sets of UPDATE, DELETE and INSERT, each with a SELECT before and after for screenshot comparison |
| `06_tests.sql` | Part A: 12 statements that deliberately violate constraints (each should fail); Part B: 6 data consistency checks (each should return 0) |
| `run_all.sql` | Runs all of the files above in order |
| `sample_output.txt` | Output of one full run, for comparison |

**How to run**
- SQL Developer: open `run_all.sql` and press F5 (Run Script). All files must be in the same folder.
- SQL\*Plus or SQLcl: `@run_all.sql`
- Oracle Live SQL: the web version does not support `@` file references, so paste and run the contents of each file in order from 01 to 06.

The queries (04) run before the DML (05), so the query results reflect the original sample data.

## Schema

| Module | Tables | Notes |
|---|---|---|
| Customers | `CUSTOMER`, `CONTACT_PERSON` | One customer company has many contact persons (1:M) |
| Staff | `TEAM`, `STAFF` | Teams are Sales and Admin, Lab, Facilities and Infrastructure; `STAFF.SUPERVISOR_ID` is self-referencing |
| Products | `SUPPLIER`, `PRODUCT`, `PRODUCT_UNIT` | Products are HARDWARE, LICENCE or SERVICE; each device is stored as its own row by serial number, with its warranty period |
| Sales | `QUOTATION`, `QUOTATION_LINE`, `SALES_ORDER`, `ORDER_LINE` | Both line-item tables are M:N bridge tables; a quotation becomes at most one order (UNIQUE FK, 1:1) |
| Licensing | `LICENCE` | Software subscriptions (WatchGuard, ESET, Peplink) with expiry dates |
| Finance | `INVOICE`, `PAYMENT` | One invoice per order; an invoice can be paid in instalments. Invoice amounts are not stored but calculated from `ORDER_LINE` by a view (3NF) |
| Contracts | `CONTRACT`, `CONTRACT_ASSIGNMENT` | Maintenance and IT outsourcing contracts; assigned staff are M:N |
| Support | `SUPPORT_TICKET`, `TICKET_ASSIGNMENT` | A ticket is handled by one team; technicians and tickets are M:N, with hours logged |

```mermaid
erDiagram
  CUSTOMER ||--o{ CONTACT_PERSON : has
  CUSTOMER ||--o{ QUOTATION : requests
  CUSTOMER ||--o{ SALES_ORDER : places
  CUSTOMER ||--o{ CONTRACT : signs
  CUSTOMER ||--o{ SUPPORT_TICKET : raises
  TEAM ||--o{ STAFF : has
  STAFF |o--o{ STAFF : supervises
  STAFF ||--o{ QUOTATION : prepares
  STAFF ||--o{ SALES_ORDER : handles
  SUPPLIER |o--o{ PRODUCT : supplies
  QUOTATION ||--|{ QUOTATION_LINE : contains
  PRODUCT ||--o{ QUOTATION_LINE : "quoted in"
  QUOTATION |o--o| SALES_ORDER : "becomes"
  SALES_ORDER ||--|{ ORDER_LINE : contains
  PRODUCT ||--o{ ORDER_LINE : "sold in"
  PRODUCT ||--o{ PRODUCT_UNIT : "has units"
  SALES_ORDER |o--o{ PRODUCT_UNIT : delivers
  SALES_ORDER ||--o{ LICENCE : includes
  PRODUCT ||--o{ LICENCE : "licensed as"
  SALES_ORDER ||--o| INVOICE : billed
  INVOICE ||--o{ PAYMENT : "paid by"
  CONTRACT ||--o{ CONTRACT_ASSIGNMENT : staffs
  STAFF ||--o{ CONTRACT_ASSIGNMENT : "placed in"
  TEAM ||--o{ SUPPORT_TICKET : handles
  CONTACT_PERSON |o--o{ SUPPORT_TICKET : reports
  CONTRACT |o--o{ SUPPORT_TICKET : covers
  PRODUCT_UNIT |o--o{ SUPPORT_TICKET : "about"
  SUPPORT_TICKET ||--o{ TICKET_ASSIGNMENT : "worked by"
  STAFF ||--o{ TICKET_ASSIGNMENT : works
```

## 4 recommended SQL statements for the video demo (all in `04_queries.sql`, marked `[DEMO]`)

1. **S2 Look up a device by serial number**: which customer owns it, its warranty status and the tickets raised for it (JOIN, LEFT JOIN, CASE)
2. **T1 Licences expiring within 60 days**: customers and phone numbers to contact for renewal (date arithmetic). Two of the licences have dates calculated from the day the script runs, so the query returns results whenever it is demoed.
3. **R4 Sales performance**: number of quotations, closed deals, conversion rate and revenue per salesperson (correlated subquery)
4. **R6 Unpaid and overdue invoices**: balance and days overdue calculated through the view

## Tests (ready to use in the Testing section of the report)

**Part A: constraint tests, each should fail**

| # | Test | Expected error |
|---|---|---|
| A1 | Duplicate primary key | ORA-00001 |
| A2 | Duplicate IC number (UNIQUE) | ORA-00001 |
| A3 | Order referencing a non-existent customer | ORA-02291 |
| A4 | Deleting a customer that still has child records | ORA-02292 |
| A5 | Ticket status set to 'DONE' | ORA-02290 |
| A6 | Negative price | ORA-02290 |
| A7 | Discount above 50% | ORA-02290 |
| A8 | Licence end date before start date | ORA-02290 |
| A9 | Empty product name | ORA-01400 |
| A10 | Two orders created from the same quotation | ORA-00001 |
| A11 | Same technician assigned to the same ticket twice | ORA-00001 |
| A12 | Stock reduced below zero | ORA-02290 |

Part A ends with a `ROLLBACK`, so no data is changed.

**Part B: data consistency checks, each should return 0**: no invoice is overpaid; every sold device appears on its order; licences only refer to LICENCE products; a ticket's contact person and contract belong to the same customer; ticket status matches the closed time. Row counts for every table are listed at the end.

## Points to confirm with the group

I could not find Dzaky's final ERD, so the schema is based on the entities mentioned in the interview discussion document: CUSTOMER, STAFF, TEAM, SUPPORT TICKET, CONTRACT, QUOTATION, QUOTATION_LINE and PRODUCT UNIT (serial numbers). If the final ERD uses different table names, attributes or relationships, the ERD takes priority and the scripts will be updated. Assumptions to confirm:

- An order has only one invoice, and an invoice can be paid in several payments (the discussion document says "not sure yet whether one invoice can cover several orders").
- "Contract" is split into MAINTENANCE and OUTSOURCING, stored in one table with a type column.
- TEAM is a separate table (the discussion document asked whether it should be a table or a column).
- Service products (installation, cabling, on-site support) have no supplier, so `SUPPLIER_ID` is null.

## Material for the Challenges section (actually encountered during development)

- **Drop order**: dropping a parent table while child tables still have foreign keys raises ORA-02449. `01_drop.sql` drops child tables first and uses `CASCADE CONSTRAINTS`; ORA-00942 for tables that do not exist is ignored in PL/SQL, so the script can be re-run.
- **Derived data and 3NF**: storing the invoice total in INVOICE would duplicate ORDER_LINE and risk inconsistency, so a view calculates it on the fly instead.
- **Demo dates**: expiry and overdue queries use `SYSDATE`. If all sample data used fixed dates, the queries would return nothing when demoed a few weeks later, so two licences have dates calculated from the day of the run.
- **ORA-02292 may not come from the foreign key you expect**: in test A4, deleting customer CU001 fails on `FK_TICKET_CUST`, not `FK_ORDER_CUST`. Oracle reports the first child table it hits.
- **Version differences**: `FETCH FIRST n ROWS ONLY` needs Oracle 12c or later. If the lab runs 11g, query R3 must be rewritten with `ROWNUM`.
