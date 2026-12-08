-- Run everything in order from SQL*Plus / SQLcl / SQL Developer (F5):
--   @run_all.sql
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 250
SET PAGESIZE 100
@@01_drop.sql
@@02_create.sql
@@03_insert.sql
@@04_queries.sql
@@05_dml.sql
@@06_tests.sql
