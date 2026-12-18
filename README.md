# Radiology Hospital Information System: Database Design

Database design for the radiology department of a hospital information system, from ER model to relational schema.

## What's inside

| File | Contents |
|---|---|
| `Radiology_HIS_Report.docx` | Full report: ER model, mapping rules, table catalog, foreign keys, MySQL DDL and design notes |
| `ER-diagram.drawio` | Entity-relationship diagram: 13 entities, 17 relationships |
| `relational-mapping.drawio` | Relational schema: 19 tables, 25 foreign keys |

Open the `.drawio` files at [app.diagrams.net](https://app.diagrams.net).

## Design highlights

- **13 entities, 17 relationships** mapped to **19 tables** with **25 foreign keys**. Only one relationship is many-to-many (doctor examines patient), handled with a junction table.
- Multivalued attributes (phone numbers, department locations) are stored as separate tables with composite primary keys.
- The circular Department-Doctor dependency (chairman of a department) is resolved by adding the foreign key with `ALTER TABLE` after both tables exist.
- `ON DELETE` rules differ by table type: cascade for multivalued tables and junctions, restrict for medical records, set null for optional links.
- Target: MySQL 8 / MariaDB 10, InnoDB, utf8mb4.

## Scope

Patient registration and admission, appointment booking with room assignment and payment, doctor scan requests, reports and prescriptions, multi-hospital support with coordinates, user accounts for doctors, patients and nurses, and a contact inquiry form.
