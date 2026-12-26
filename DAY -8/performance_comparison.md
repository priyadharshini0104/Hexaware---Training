Set 1 Covering Index: Key columns first (account_id, txn_date), INCLUDE columns last (amount, txn_type, balance_after) to enable index-only seeks and drop logical reads.

Set 2 Concurrency & Bulk Load: READ COMMITTED can block or allow anomalies; SNAPSHOT avoids reader blocking; SERIALIZABLE prevents double booking at higher lock contention; 100k-row inserts are faster without secondary indexes and slower with them.

Set 3 Indexing & Isolation: Composite order/category indexes replace scans with seeks; PRIMARY KEY and UNIQUE enforce integrity via clustered/unique indexes; extra indexes add INSERT/UPDATE/DELETE maintenance overhead; SNAPSHOT returns prior committed rows during open updates while READ COMMITTED waits.