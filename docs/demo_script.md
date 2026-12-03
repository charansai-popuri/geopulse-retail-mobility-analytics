# Demo script (about 5 minutes)

## 1. The problem (30 s)
Retail stores want to know when people are near them and whether nearby stores share the same customers.
I built a pipeline: Python ping generator -> Snowflake -> Sedona on PySpark -> dbt -> Kepler.gl.

## 2. Data (30 s)
- Mock GPS pings for Bengaluru: 2,984,430 pings, validated with 12 checks.
- Loaded into Snowflake table RAW_PINGS with a GEOGRAPHY column.
- Show: the row count query in Snowsight.

## 3. Spatial audit (1 min)
- Run: `python spatial\catchment_test.py --file data\raw\pings_large.csv`
- Point out: 500 m circles around 3 stores, join on about 3 million pings in about 336 seconds with 4 GB of memory and no memory errors.
- Results: Store A 22,605 pings from 3,829 devices, Store B 21,425 from 3,506, Store C 21,153 from 3,421.
- Checked against plain Python: within 0.25%.

## 4. dbt data integrity (1 min)
- Run in dbt_geopulse: `dbt run` then `dbt test`.
- Show the peak_vs_night table in Snowsight: rush hours about 1,700 unique visitors per hour at Store A against about 355 at night, about 5 times higher.

## 5. Cannibalization (1 min)
- Show CANNIBALIZATION_SUMMARY and STORE_OVERLAP in Snowsight.
- 25.4% of devices visited more than one store; Stores A and B overlap most (1,948 devices, 50.9% of Store A's devices).

## 6. Map (1 min)
- Open the Kepler.gl map with data/processed/kepler_hourly_visitors.csv.
- Play the time slider: the 8-9 AM and 5-6 PM spikes against midday and night.

## 7. Limits and next steps (30 s)
- Mock data, not real devices.
- Kepler.gl is shown on the Kepler.gl demo site; embedding it in the React app is in progress.
- Airflow automation is not built yet.