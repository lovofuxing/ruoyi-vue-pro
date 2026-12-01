# 教育 SaaS 模块文档（ALTA-11 重梳版）

本目录是教育业务的需求与设计文档，按**业务模块**分文件夹，一个模块一个目录。本轮只做需求与设计：不含 `src/` 代码、不在任何数据库执行 SQL、不进开发流程。

## 1. 模块清单

| 目录 | 模块 | FR | AC | TBL | API | 菜单 |
|---|---|---|---|---|---|---|
| `01-lead/` | 销售线索 | 7 | 10 | 2 | 19 | 4 |
| `02-student/` | 学员 | 8 | 9 | 2 | 17 | 1 |
| `03-course/` | 课程与收费 | 7 | 9 | 2 | 11 | 1 |
| `04-class/` | 班级与分班 | 10 | 11 | 3 | 12 | 1 |
| `05-schedule/` | 排课与课次 | 10 | 12 | 3 | 19 | 2 |
| `06-attendance/` | 点名与考勤 | 6 | 8 | 2 | 7 | 1 |
| `07-teacher/` | 老师 | 6 | 6 | 1 | 6 | 1 |
| `08-order/` | 订单·收款·退费 | 8 | 10 | 4 | 18 | 3 |
| `09-account/` | 课时账户 | 8 | 9 | 3 | 9 | 1 |
| `10-reconcile/` | 课时对账 | 6 | 6 | 2 | 7 | 1 |
| `11-setting/` | 机构设置 | 5 | 5 | 2 | 4 | 1 |
| `12-tutoring/` | 私教约课 | 8 | 8 | 1 | 3 | 1 |
| `13-data/` | 数据中心 | 4 | 4 | 0 | 4 | 2 |
| `14-reservation/` | 班级约课 | 9 | 9 | 1 | 6 | 1 |

横向总表在 `cross/`：术语、权限点、菜单、错误码、非功能、验收矩阵、决策、风险、待决项。

## 2. 每个模块的四件套

| 文件 | 内容 | 编号 |
|---|---|---|
| `README.md` | 范围、菜单与权限点、接口清单、数据表、依赖 | `PERM-` `API-` `TBL-` |
| `prd.md` | 功能清单、字段清单、流程、验收标准 | `FR-` `AC-` |
| `design.md` | 表设计（字段/类型/可空/默认值/索引）、接口契约（入参/出参/错误码/权限点）、状态机 | `TBL-` `API-` |
| `sql/ddl.sql` | 本模块建表语句（只登记文本，不执行） | — |

## 3. 模块依赖

```mermaid
flowchart LR
  lead[01 销售线索] --> student[02 学员]
  student --> order[08 订单收款退费]
  course[03 课程] --> class[04 班级]
  course --> price[课程标准收费]
  class --> lesson[05 排课课次]
  lesson --> att[06 点名考勤]
  att --> account[09 课时账户]
  order --> account
  account --> rec[10 课时对账]
  teacher[07 老师] --> class
  teacher --> lesson
  setting[11 机构设置] --> lead
  data[13 数据中心] --> order
  data --> att
  tutor[12 私教课专题] -.结论并入.-> course
  tutor -.-> class
  tutor -.-> account
```

## 4. 阅读顺序

1. 先读本文件与 `cross/07-decisions.md`（36 条决策），再看模块。
2. 业务同学读各模块 `prd.md`；开发同学读 `design.md` 与 `sql/ddl.sql`。
3. 待拍板项在 `cross/09-open-questions.md`，未清零不进拆票。

## 5. 旧文档 → 新文档映射

| 旧文件（`docs/architecture/ALTA-11-education-saas/`） | 去向 |
|---|---|
| `requirements/01-scope-and-roles.md` | `README.md` 第 1 节 + `cross/02-permissions.md` 角色矩阵 |
| `requirements/02-module-map.md` | `cross/03-menu.md` + 各模块 `README.md` |
| `requirements/03-functional-spec.md` | 各模块 `prd.md` 第 3/5 节 |
| `requirements/04-field-spec.md` | 各模块 `prd.md` 第 4 节 |
| `requirements/05-flows-and-states.md` | 各模块 `prd.md` 第 5 节 + `design.md` 第 3 节 |
| `requirements/06-acceptance-matrix.md` | 各模块 `prd.md` 第 6 节 + `cross/06-acceptance.md` |
| `design/01-architecture.md` | `README.md` + `cross/07-decisions.md` |
| `design/02-data-model.md` | 各模块 `design.md` 第 1 节 |
| `design/03-api-contract.md` | 各模块 `design.md` 第 2 节 |
| `design/04-permissions-and-menu.md` | `cross/02-permissions.md` + `cross/03-menu.md` |
| `design/05-config-and-nfr.md` | `cross/05-nfr.md` + `11-setting/prd.md` 第 3 节 |
| `design/06-boundaries-and-decisions.md` | `cross/07-decisions.md` + `cross/08-risks.md` |
| `design/07-tenant-provisioning.md` | `11-setting/prd.md` 第 9 节 |
| `design/08-nfr-verification.md` | `cross/05-nfr.md` 第 3/4 节 |
| `design/10-table-spec.md` | 各模块 `design.md` 第 1 节（`TBL-` 唯一来源） |
| `design/11-risks.md` | `cross/08-risks.md` |
| `design/sql/V1–V4` | `cross/sql/V1–V3` + 各模块 `sql/ddl.sql` |

旧目录不在本分支保留（`master-jdk25` 上本来就没有 `docs/`），历史版本见分支 `docs/alta-11-design` 与已关闭的 PR #1。

## 6. 规模

| 项 | 数量 |
|---|---|
| 模块目录 | 14 |
| 数据表 `TBL-` | 28 |
| 接口 `API-` | 142 |
| 权限点 `PERM-` | 76 |
| 菜单行 | 87 |
| 错误码 | 68 |
| 设计决策 `D-` | 36 |
| 风险 `RISK-` | 15 |
| 待决项 `OP-` | 12 |
