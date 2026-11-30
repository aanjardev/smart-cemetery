# Authentication & Security

## Keputusan MVP

Gunakan JWT. Implementasi yang direkomendasikan adalah **Supabase Auth** untuk registrasi/login dan backend Node.js memverifikasi JWT.

Ini menjaga opsi tetap terbuka karena:

- tidak bergantung pada Firebase;
- database juga dapat menggunakan Supabase PostgreSQL;
- backend tetap mengendalikan authorization dan business logic.

## Authentication Flow

```mermaid
sequenceDiagram
    participant M as Mobile
    participant A as Supabase Auth
    participant B as Backend

    M->>A: email + password
    A-->>M: access token
    M->>B: Authorization Bearer JWT
    B->>B: verify signature / claims
    B->>B: load local profile + role
    B-->>M: protected response
```

## Role Source of Truth

Jangan percaya role yang dikirim dari mobile.

Backend membaca role dari:

- database application profile; atau
- trusted custom claim yang dikelola server.

## Registration

### Public User

Boleh self-register.

### Officer

Tidak boleh self-register sebagai officer.

Flow:

1. admin membuat/invite auth user;
2. backend membuat profile `officer`;
3. admin menambahkan cemetery assignment.

### Admin

Dibuat melalui seed/manual secure process.

## PII Protection

Field private tidak muncul pada endpoint public:

- NIK;
- phone;
- address;
- identity document;
- administrative document.

## Document Access

Administrative document disimpan private.

Backend menghasilkan signed URL berumur pendek jika user berhak melihat file.

## Password

Jika Supabase Auth digunakan, password tidak pernah disimpan pada database aplikasi.

## Environment Secret

Dilarang commit:

- database password;
- service role key;
- JWT secret;
- storage key;
- Google Maps key unrestricted.

Gunakan `.env` lokal dan secret management pada deployment.
