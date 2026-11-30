# Coding Conventions

## Language

- code, schema, API: English;
- UI: Indonesian;
- documentation: Indonesian dengan istilah teknis English.

## Backend Naming

```text
camelCase     variable/function
PascalCase    class/type
snake_case    database column
kebab-case    file bila tim memilih pola ini
```

Pilih satu pola file dan konsisten.

## API Naming

Gunakan noun plural:

```text
/cemeteries
/plots
/applications
```

Hindari:

```text
/getCemetery
/updatePlotStatus
```

Gunakan HTTP method.

## Status

Enum di API menggunakan uppercase:

```text
AVAILABLE
RESERVED
OCCUPIED
```

## Time

- transport: ISO 8601;
- database: timestamptz UTC;
- display: local timezone.

## Validation

Semua external input harus divalidasi pada boundary.

Backend disarankan memakai:

- Zod;
- Joi;
- schema validator setara.

## Error

Jangan melempar arbitrary message ke client.

Gunakan typed application error:

```text
code
message
details
httpStatus
```

## Transaction

Business operation multi-table harus berada di service layer dan memakai database transaction.

## Logging

Structured JSON log direkomendasikan.

Jangan log:

- password;
- access token;
- service key;
- full identity document.
