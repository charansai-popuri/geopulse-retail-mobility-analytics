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

## Status
- [x] Week 1: mock GPS ping generator v1 (commuter routine, 1,000 devices)
- [x] Week 1: ping validator v1 (12 quality checks)
- [x] Week 1: scale generator up to millions of pings
- [x] Week 1: Snowflake setup, GEOGRAPHY tables and data load
- [x] Week 2: Sedona 500 m catchment join on the small file (matches a plain-Python check)
- [x] Week 2: catchment join on the 3 million ping file (336 s, no memory errors)
- [x] Week 2: dbt hourly unique visitors per store
- [ ] Mid review: spatial audit and data integrity check
- [x] Week 3: dbt cannibalization models (devices visiting more than one store, store overlap)
- [x] Week 3: Kepler.gl map (shown on the Kepler.gl demo site with the time slider; React app created and Kepler.gl installed, embedding not done)
- [ ] Week 4: Airflow automation, 3D H3 hexagons (not built yet); 24-hour animation done in the Kepler.gl time slider
- [ ] Final: report, PPT, demo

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

