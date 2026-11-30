# Project Structure

## Monorepo Recommendation

```text
smart-cemetery/
├── apps/
│   └── mobile/
│       ├── lib/
│       ├── test/
│       └── pubspec.yaml
├── services/
│   └── api/
│       ├── src/
│       │   ├── modules/
│       │   ├── middleware/
│       │   ├── shared/
│       │   └── app.ts
│       ├── test/
│       └── package.json
├── database/
│   ├── migrations/
│   ├── seeds/
│   └── README.md
├── docs/
├── scripts/
├── .env.example
├── .gitignore
└── README.md
```

## Backend Module

```text
modules/
├── auth/
├── cemeteries/
├── search/
├── graves/
├── plots/
├── applications/
├── reservations/
├── officers/
├── sync/
├── files/
└── audit/
```

Per module:

```text
controller
service
repository
schema/validator
types
routes
tests
```

## Flutter Feature Structure

```text
lib/
├── app/
├── core/
│   ├── api/
│   ├── auth/
│   ├── database/
│   ├── location/
│   ├── sync/
│   └── utils/
├── features/
│   ├── home/
│   ├── search/
│   ├── cemetery/
│   ├── navigation/
│   ├── application/
│   └── officer/
└── main.dart
```

Hindari satu folder global besar berisi semua screen/model/service.
