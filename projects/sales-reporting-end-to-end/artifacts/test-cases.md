# Test Cases: Sales Model and Report Suite

Template used before UAT and production release. Values are illustrative.

| ID | Area | Test | Expected result |
|---|---|---|---|
| D-01 | Data | Sales fact row count vs warehouse for the last 30 days | Equal |
| D-02 | Data | Duplicate source record IDs in the sales fact | 0 rows |
| D-03 | Data | Fact keys missing from each dimension (store, product, date, company) | 0 rows |
| D-04 | Data | Date dimension relative columns populated for all future rows | No NULLs |
| M-01 | Measures | Written Sales by store × day vs warehouse T-SQL | 0 differences |
| M-02 | Measures | Delivered Sales and order counts by store × day vs warehouse | 0 differences |
| M-03 | Measures | Budget by store × category vs plan table | 0 differences |
| M-04 | Measures | Traffic uses preferred counters only | Matches warehouse preferred total |
| M-05 | Measures | LFL excludes every store in the exceptions table | Excluded stores return blank in LFL |
| P-01 | Parity | Ported measures vs old model, last full week, by store | Query returns no rows |
| T-01 | Periods | Daily run on a Tuesday: WTD = Monday only | Pass |
| T-02 | Periods | Monday run: WTD = full previous Mon–Sun | Pass |
| T-03 | Periods | Fiscal week spanning two fiscal months | WTD includes all days of the week |
| T-04 | Periods | First day of a fiscal month / quarter / year | MTD / QTD / YTD = previous complete period, not blank |
| T-05 | Periods | LY for a Monday | Compares with the Monday 364 days earlier |
| T-06 | Periods | Daily report run mid-day | No sales from today in any this-year column |
| R-01 | Reports | Each report section total = sum of its regions / categories | Equal |
| R-02 | Reports | Percentage KPIs show 1 decimal; values show thousand separators | Pass |
| R-03 | Reports | RAG colours: ≥0 green, ≥−5% amber, below −5% red | Pass |
| R-04 | Reports | Placeholder and zero KPIs hidden | Pass |
| R-05 | Reports | Report header shows correct fiscal week and date range | Pass |
| R-06 | Reports | All 8 reports render to PDF within the subscription window | Pass |
| S-01 | Release | Reports in Prod point at the Prod certified model | Pass |
| S-02 | Release | Subscriptions run after the model refresh | Pass |
| S-03 | Release | App audiences show the correct reports to each group | Pass |
| U-01 | UAT | Side-by-side with existing packs for several trading days, including a Monday and a month start | All differences explained and signed off |
