# GeoPulse: Hyper-Local Retail Mobility Analytics

Infotact Solutions internship, Batch-22, Data Analytics (solo project).
Period: 10 Nov 2026 to 10 Dec 2026.

## Problem
Retailers pick store locations from static census data and risk opening a
store that cannibalizes an existing one. GeoPulse uses mobile GPS pings to
measure real foot traffic around store locations.

## Pipeline
Python ping generator -> Snowflake (GEOGRAPHY) -> Apache Sedona spatial joins
-> dbt hourly footfall models -> Kepler.gl map -> Airflow daily runs

## Architecture
![GeoPulse architecture](docs/architecture.png)

The diagram was generated from the repository with GitDiagram, so some arrow labels are approximate. `STORE_VISITS` is a Snowflake table created by `sql/03_store_visits.sql`, not a dbt model, and the dotted arrow from the Kepler CSV to the React app is planned, not built.

## Status
- [x] Week 1: mock GPS ping generator v1 (commuter routine, 1,000 devices)
- [x] Week 1: ping validator v1 (12 quality checks)
- [x] Week 1: scale generator up to millions of pings
- [x] Week 1: Snowflake setup, GEOGRAPHY tables and data load
- [x] Week 2: Sedona 500 m catchment join on the small file (matches a plain-Python check)
- [x] Week 2: catchment join on the 3 million ping file (336 s, no memory errors)
- [x] Week 2: dbt hourly unique visitors per store
- [x] Mid review: spatial audit and data integrity check
- [x] Week 3: dbt cannibalization models (devices visiting more than one store, store overlap)
- [x] Week 3: Kepler.gl map (shown on the Kepler.gl demo site with the time slider; React app created and Kepler.gl installed, embedding not done)
- [ ] Week 4: 3D H3 hexagons: dbt model built (28,328 rows), 3D map view not shown yet; Airflow automation not built; 24-hour animation done in the Kepler.gl time slider
- [ ] Final: report, PPT, demo

## Results
- 2,984,430 mock pings for 50,000 devices loaded into Snowflake.
- 500 m catchment join on all pings: 336 s, 4 GB driver memory, no memory errors.
  Store A 3,829 devices, Store B 3,506, Store C 3,421.
- Rush hours (8 to 9 and 17 to 18) show about 1,700 unique visitors per hour at
  Store A against about 355 at night, about 5 times higher.
- Cannibalization: 25.4% of devices visited more than one store; Stores A and B
  overlap most (1,948 devices, 50.9% of Store A's devices).

  ## Limits
- The data is mock, not real devices.
- Kepler.gl is shown on the Kepler.gl demo site; it is installed in `web/` but not yet embedded in the React app.
- Airflow automation and 3D H3 hexagons are not built.
- `npm audit` reports vulnerabilities in old packages inside Kepler.gl's dependencies; they were not auto-fixed to avoid breaking the map.

## How to run
### 1. Generate mock GPS pings
```
python generator\generate_pings.py
python generator\generate_pings.py --devices 50000 --output data\raw\pings_large.csv
```
The first command makes 1,000 devices (about 60,000 pings). The second makes
50,000 devices (about 3 million pings, 140 MB). Columns: DeviceID, Lat, Long,
Timestamp. CSV files are not committed to Git because `data/raw/` is in `.gitignore`.

### 2. Validate the data
```
python generator\validate_pings.py
python generator\validate_pings.py --file data\raw\pings_large.csv
```
Runs 12 checks and reads the file one row at a time, so it works on millions
of rows. Expected: `12 of 12 checks passed.`

### 3. Create Snowflake objects and load the pings
Run `sql/01_create_objects.sql` in a Snowflake workspace, one statement at a time.
Upload `data/raw/pings_large.csv` to the stage `GEOPULSE_DB.RAW.PINGS_STAGE`
(Ingestion > Add Data > Load files into a Stage), then run `sql/02_load_pings.sql`.
Expected: 2,984,430 pings, 50,000 devices.

### 4. Set up Spark and Sedona
See `docs/spark_setup.md`. Then check the setup with:
```
python spatial\hello_sedona.py
```
Expected: a table showing `POINT (77.5946 12.9716)`.
For circles measured in metres you also need the GeoTools jar (see the last section of `docs/spark_setup.md`).

dbt uses its own environment: `python -m venv .venv-dbt`, activate it, then `pip install -r requirements-dbt.txt`.

### 5. Run the 500 m catchment join
```
python spatial\catchment_test.py
```
Draws a 500 m circle around each store and counts pings and devices inside it.
Expected on the small file: Store A 428 pings (64 devices), Store B 501 (62),
Store C 462 (75).
On the large file (about 3 million pings, takes about 5 minutes):
```
python spatial\catchment_test.py --file data\raw\pings_large.csv
```
Expected: Store A 22,605 pings (3,829 devices), Store B 21,425 (3,506), Store C 21,153 (3,421).

### 6. Hourly unique visitors per store
```
python spatial\hourly_visitors.py --file data\raw\pings_large.csv
```
Saves `data/processed/hourly_visitors.csv` (store, hour, unique_visitors). Morning (8 to 9) and evening (17 to 18) hours should be about five times the night hours.

### 7. Build the dbt models
```
cd dbt_geopulse
..\.venv-dbt\Scripts\Activate.ps1
dbt seed
dbt run
dbt test
```
Builds `hourly_footfall`, `peak_vs_night`, `cannibalization_summary` and `store_overlap` in `GEOPULSE_DB.ANALYTICS`.
You need your own `profiles.yml` in `C:\Users\<you>\.dbt\`. Never commit it.

### 8. Kepler.gl map data and web app
```
python spatial\make_kepler_csv.py
cd web
npm install
npm run dev
```
`make_kepler_csv.py` writes `data\processed\kepler_hourly_visitors.csv` (store, latitude, longitude, hour, time, unique_visitors), which you can drag onto https://kepler.gl/demo.
`npm run dev` starts the React app at http://localhost:5173/. Kepler.gl is not added to it yet.

