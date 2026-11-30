# File Storage

## Storage Strategy

Gunakan object storage. Supabase Storage direkomendasikan bila database/auth juga memakai Supabase.

## Bucket

Contoh:

```text
officer-evidence
application-documents
```

## Visibility

### officer-evidence

Default private pada MVP.

### application-documents

Selalu private.

## Object Key

```text
application-documents/{applicationId}/{uuid}.jpg
officer-evidence/{cemeteryId}/{plotId}/{uuid}.jpg
```

Jangan gunakan NIK atau nama orang pada object key.

## Upload Flow

1. mobile resize/compress;
2. mobile meminta upload authorization;
3. file di-upload;
4. backend menyimpan attachment metadata;
5. business entity menyimpan attachment ID.

## Validation

Server/storage policy memeriksa:

- MIME type;
- size;
- ownership;
- category.

## Suggested MVP Limits

- image: maksimal 2–4 MB setelah compression;
- document: maksimal 5 MB;
- type: JPEG/PNG/PDF sesuai category.

Nilai final dapat disesuaikan.

## Cleanup

Jika draft dibatalkan, orphan attachment dapat dibersihkan melalui scheduled job/manual development task.
