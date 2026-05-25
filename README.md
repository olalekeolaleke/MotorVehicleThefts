## Project Overview
This project analyses motor vehicle theft data from New Zealand 
using SQL Server. It explores theft patterns across regions, 
vehicle types, makes, and time periods.

---

## Tools Used
- SQL Server (via Docker)
- VS Code (mssql extension)
- Git & GitHub

---

## Project Structure
MotorVehicleThefts/
├── data/                           # Raw CSV files
├── screenshots/                    # Query result screenshots
│   ├── 01_eda_queries/
│   ├── 02_window_functions/
│   └── 03_views_and_procedures/
└── MotorVehicleThefts_queries.sql  # All SQL queries

---

## Dataset
| Table | Rows | Description |

| stolen_vehicles | 4,553 | Core theft records |
| locations | 16 | NZ regions and population |
| make_details | 138 | Vehicle make and type |

---

## Section 1: Exploratory Data Analysis (EDA)
Key questions answered:
- How many vehicles were stolen in total?
- What are the most common vehicle types stolen?
- Which regions have the most thefts?
- What are the most stolen car makes?
- Which colours are most commonly stolen?
- How do thefts trend month over month?

---

## Section 2: Window Functions
Advanced analysis using:
- `RANK()` — Ranking vehicle types and makes by theft count
- `PARTITION BY` — Ranking within each region
- `SUM() OVER()` — Running total of thefts over time
- `LAG()` — Month over month theft change
- `AVG() OVER()` — Comparing regions to overall average

---

## Section 3: Views & Stored Procedures
Created reusable database objects:
- `vw_theft_details` — Full theft details in one place
- `vw_region_summary` — Theft summary by region
- `vw_make_type_summary` — Luxury vs Standard comparison
- `sp_thefts_by_region` — Filter thefts by region
- `sp_thefts_by_make_type` — Filter by Luxury or Standard
- `sp_top_stolen_by_year` — Top stolen vehicles by year

---

## Key Findings
- **Auckland** had the highest number of vehicle thefts
- **Stationwagon** was the most commonly stolen vehicle type
- Thefts peaked in **March 2022**
- **Standard** makes were stolen far more than Luxury ones

---

## Author
Olaleke Sangogade
[GitHub](https://github.com/olalekeolaleke)