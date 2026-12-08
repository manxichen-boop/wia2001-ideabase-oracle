# WIA2001 Group 11：Ideabase Oracle 数据库

这是 Assignment 2 的 Oracle 实现：18 张表、样例数据、DML、查询和测试。在 Oracle Database 23ai Free 里从头跑过两遍，都没有出现意料之外的报错。

## 文件和运行顺序

| 文件 | 内容 |
|---|---|
| `01_drop.sql` | 删除全部表和视图，所以脚本可以反复重跑 |
| `02_create.sql` | DDL：18 张表（PK、FK、UNIQUE、CHECK、NOT NULL、DEFAULT），ALTER TABLE 示例，3 个索引，1 个视图 `V_INVOICE_SUMMARY` |
| `03_insert.sql` | 样例数据（约 260 行，客户和员工都是虚构的） |
| `04_queries.sql` | 22 条查询，按用户需求分类：Searching、Tracking、Reporting、Nested |
| `05_dml.sql` | 8 组 UPDATE、DELETE、INSERT，每组前后都有 SELECT，可以截图对比 |
| `06_tests.sql` | A 部分：12 条故意违反约束的语句（每条都应该报错）；B 部分：6 项数据一致性检查（结果都应该是 0） |
| `run_all.sql` | 按顺序跑上面全部文件 |
| `sample_output.txt` | 一次完整运行的输出，可以对照 |

**运行方法**
- SQL Developer：打开 `run_all.sql`，按 F5（Run Script）。几个文件要放在同一个文件夹。
- SQL\*Plus 或 SQLcl：`@run_all.sql`
- Oracle Live SQL：网页版不支持 `@` 引用文件，按 01 到 06 的顺序把每个文件的内容贴进去运行。

查询（04）排在 DML（05）前面，这样查询结果对应的是原始样例数据。

## 表结构

| 模块 | 表 | 说明 |
|---|---|---|
| 客户 | `CUSTOMER`、`CONTACT_PERSON` | 一家客户公司有多个联系人（1:M） |
| 员工 | `TEAM`、`STAFF` | 团队有 Sales and Admin、Lab、Facilities、Infrastructure；`STAFF.SUPERVISOR_ID` 自引用 |
| 产品 | `SUPPLIER`、`PRODUCT`、`PRODUCT_UNIT` | 产品分 HARDWARE、LICENCE、SERVICE 三类；每台设备按序列号单独存一行，记录保修期 |
| 销售 | `QUOTATION`、`QUOTATION_LINE`、`SALES_ORDER`、`ORDER_LINE` | 两个行项目表都是 M:N 的桥接表；一张报价单最多变成一张订单（UNIQUE FK，1:1） |
| 授权 | `LICENCE` | 软件订阅（WatchGuard、ESET、Peplink），有到期日 |
| 财务 | `INVOICE`、`PAYMENT` | 一张订单一张发票；一张发票可以分期付款。发票金额不另外存，由视图从 `ORDER_LINE` 算出（符合 3NF） |
| 合约 | `CONTRACT`、`CONTRACT_ASSIGNMENT` | 维护合约和 IT 外包合约；外派员工是 M:N |
| 售后 | `SUPPORT_TICKET`、`TICKET_ASSIGNMENT` | 工单交给一个团队；技术员和工单是 M:N，记录工时 |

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

## 视频推荐演示的 4 条 SQL（都在 `04_queries.sql`，标了 `[DEMO]`）

1. **S2 按序列号查设备**：设备属于哪个客户、保修状态、报过哪些工单（JOIN、LEFT JOIN、CASE）
2. **T1 60 天内到期的授权**：列出要联系续费的客户和电话（日期计算）。其中 2 条授权的日期按运行当天计算，所以哪天演示都会有结果。
3. **R4 销售业绩**：每位销售的报价数、成交数、转化率、营业额（关联子查询）
4. **R6 未付清和逾期发票**：用视图算余额和逾期天数

## 测试（报告 Testing 部分可以直接用）

**A 部分：约束测试，每条都应报错**

| # | 测试 | 预期错误 |
|---|---|---|
| A1 | 主键重复 | ORA-00001 |
| A2 | IC 号码重复（UNIQUE） | ORA-00001 |
| A3 | 订单指向不存在的客户 | ORA-02291 |
| A4 | 删除还有子记录的客户 | ORA-02292 |
| A5 | 工单状态写成 'DONE' | ORA-02290 |
| A6 | 价格为负 | ORA-02290 |
| A7 | 折扣超过 50% | ORA-02290 |
| A8 | 授权到期日早于开始日 | ORA-02290 |
| A9 | 产品名称为空 | ORA-01400 |
| A10 | 同一报价单生成两张订单 | ORA-00001 |
| A11 | 同一技术员重复分配到同一工单 | ORA-00001 |
| A12 | 库存减到负数 | ORA-02290 |

A 部分最后有 `ROLLBACK`，不会改动数据。

**B 部分：数据一致性检查，结果都应为 0**：没有多付的发票；每台售出设备都在对应订单上；授权只对应 LICENCE 类产品；工单的联系人和合约属于同一客户；工单状态和关闭时间一致。最后列出每张表的行数。

## 要和组员对一下的地方

我找不到 Dzaky 的最终 ERD，所以表结构是根据访谈讨论文档里提到的实体设计的：CUSTOMER、STAFF、TEAM、SUPPORT TICKET、CONTRACT、QUOTATION、QUOTATION_LINE、PRODUCT UNIT（序列号）。如果最终 ERD 的表名、属性或关系不一样，以 ERD 为准，这边改脚本就行。几个假设需要确认：

- 一张订单只开一张发票，一张发票可以分多次付款（讨论文档里写了"还不确定一张发票能否包含多张订单"）。
- "contract" 分成 MAINTENANCE 和 OUTSOURCING 两种，用同一张表加类型字段区分。
- TEAM 做成独立的表（讨论文档里问过它应该是表还是字段）。
- 服务类产品（安装、布线、上门支持）没有供应商，`SUPPLIER_ID` 为空。

## Challenges 部分的素材（开发中真实遇到的）

- **删表顺序**：子表有外键时直接删父表会报 ORA-02449。`01_drop.sql` 先删子表，并加 `CASCADE CONSTRAINTS`；表不存在时的 ORA-00942 用 PL/SQL 忽略，所以脚本可以重跑。
- **派生数据和 3NF**：发票总额如果存在 INVOICE 表里，会和 ORDER_LINE 重复，也可能不一致。所以改用视图实时计算。
- **演示日期**：到期、逾期这类查询用 `SYSDATE`，如果样例数据全用固定日期，过几周再演示就查不到结果。所以两条授权改成按运行当天计算日期。
- **ORA-02292 不一定来自你以为的外键**：测试 A4 删除客户 CU001 时，报错的是 `FK_TICKET_CUST`，不是 `FK_ORDER_CUST`。Oracle 报的是它最先碰到的那个子表。
- **版本差异**：`FETCH FIRST n ROWS ONLY` 要 Oracle 12c 以上。如果实验室是 11g，查询 R3 要改成 `ROWNUM`。
