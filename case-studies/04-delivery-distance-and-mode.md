# Case Study 4: Delivery Distance to Nearest DC and Delivery Mode Mapping

**Role:** Solution designer (distance), Power BI Developer (delivery mode), validation and business follow-up
**Stack:** T-SQL, Fabric/SQL data warehouse, Power BI (DAX, DAX query view), Python, Azure DevOps
**Period:** November – December 2026

## Summary

The business wanted to analyse delivery fees by delivery method, zone and distance. I delivered two linked pieces:

- **A. Delivery distance.** A new postcode dimension giving every delivery order its **Nearest DC** and **straight-line distance**, calculated exactly as the order management system (OMS) does. It matches **99.9%** of delivery orders that have an address. After deployment I found a data defect and verified **97 of 97** sampled postcodes to within 0.05 km.
- **B. Delivery mode mapping.** A corrected classification across **~41M sales lines**, with all 12 input combinations verified. It also surfaced **2.7M lines (6.6%)** with no mode, which went to the business for a decision.

## Part A: Delivery distance

### Design decisions

| Question | Finding / decision |
|---|---|
| Distance method | Straight-line **haversine** with the OMS's own parameters (earth radius, numeric types). I recalculated 5 suburbs independently, and they matched to **4 decimal places** |
| Which address? | The delivery postcode on the order header is the customer's, not the store's (checked on sample orders). I rejected three other address sources |
| Grain | Suburb was blank on almost all orders, so the grain changed to **postcode + state**, using the average of each postcode's suburb coordinates |
| Border towns | Some postcodes cross state lines. Fall back to postcode only and break ties by shortest distance |
| DCs | Confirmed 4 DCs against the OMS export. Flagged that the OMS file stores latitudes **without the minus sign** |

### Join coverage (2.27M delivery orders, profiled read-only on PROD)

| Match rule | Share |
|---|---|
| Postcode + state | 97.5% |
| Postcode only (border towns) | ~0.4% |
| No address / PO box | ~2.1% → `UNKNOWN` member |

### Build

- A postcode dimension rebuilt by a stored procedure with a **guard that aborts before deleting if no DCs are found**, transaction rollback and a single load timestamp ([sample](../samples/sql/haversine-nearest-dc.sql)).
- A new key on the sales fact, set only for delivery lines. All write scripts were marked **DEV-only**.
- A **reporting guide**: never sum distance; average it per order, not per line; label it "straight line" (road distance is typically 20–40% longer).

### Post-deployment defect

After deployment, distances were wrong. I separated **"the formula is wrong"** from **"the inputs are wrong"**:

- I re-verified the formula with fixed coordinates in SQL and Python (expected ~21.65 km for a known pair).
- I built a symptom → cause table so the engineer's results would point straight to the defect:

| Symptom | Likely cause |
|---|---|
| ~7,500 km for a local postcode | Latitude sign missing |
| ~50× too large | No degrees→radians conversion |
| Wrong DC or odd values in one environment | DC coordinates missing in the warehouse dimension |
| ~0.6× expected | Converted to miles |

**Root cause:** the DC dimension load was missing the UPDATE that writes DC coordinates. The procedure was correct but had nothing valid to measure against. The engineer fixed the source load, which is better than my prepared fallback of hard-coding coordinates.

**Validation:** all 4 DCs correct; 10 spot checks within 1.6 km of my independent calculations; **97/97** sampled postcodes within **0.05 km**.

## Part B: Delivery mode mapping

### Problem

The business owner found three defects in the Delivery Mode column: a carrier-delivery mode mapped to the wrong fulfilment value, pickups counted only for some store types, and a **misspelled label** that broke text filters.

### Solution

I wrote a priority-ordered `SWITCH(TRUE())` where **branch order is the business rule**, driven from a new modified fulfilment column (which needed a schema refresh).

I wrote the **expected mapping table first**, as a test oracle, before looking at the data. That way the validation tested the rule, not just the output.

### Validation

- A matrix visual of store type × fulfilment value × mode confirmed each combination lands in exactly one mode.
- Row counts by combination in DAX query view showed all **12 of 12** combinations mapped as specified.
- It also exposed **2.7M lines (6.6%)** with no mode (drop-ship, taken and N/A). I raised these to the business rather than guessing a bucket.

## Outcome

- Delivery reports now show correct modes, and distance-based fee analysis is possible for the first time.
- Open decisions went to the business as a clear list: DC naming, cross-border state allocation, drop-ship distance and distance bands for stage 2.

## Lessons

- Match the source system exactly, including its numeric types, before improving on it.
- Separate formula errors from input errors before touching code.
- Write the expected result table before running the validation.
