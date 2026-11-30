# Search & Availability

## Search Grave

### Input

- free text;
- cemetery ID optional;
- block ID optional;
- plot number optional.

### Partial Search

PostgreSQL:

```sql
WHERE deceased_name ILIKE '%' || :q || '%'
```

Untuk skala lebih besar, gunakan trigram index.

## Ranking MVP

Prioritas:

1. exact normalized match;
2. prefix match;
3. partial match.

## Public Search Result

Boleh menampilkan:

- grave ID;
- deceased name;
- cemetery name;
- block;
- plot number;
- burial date;
- public location.

Tidak boleh:

- applicant NIK;
- phone;
- address;
- private documents.

## Availability

Availability dihitung berdasarkan status sebenarnya.

Contoh:

```text
Total plots: 20
Occupied: 15
Reserved: 2
Restricted: 1
Inactive: 0
Available: 2
```

Available **bukan**:

```text
total - occupied
```

karena reserved/restricted/inactive tidak dapat diajukan.

## Occupancy Percentage

Untuk kebutuhan visual:

```text
occupied / total plots * 100
```

Jika ingin operational occupancy, definisinya harus dipisahkan.

## Cache

Mobile boleh menghitung summary dari cached plot saat offline, tetapi harus diberi label:

```text
Last updated: ...
```

Summary server tetap menjadi nilai resmi.
