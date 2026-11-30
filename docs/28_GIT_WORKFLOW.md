# Git Workflow

## Branches

Untuk tim kecil:

```text
main
feature/*
fix/*
docs/*
```

Tidak perlu `develop` jika workflow masih sederhana.

## Example

```text
feature/grave-search
feature/offline-sync
fix/reservation-race-condition
docs/api-spec
```

## Commit Convention

Disarankan Conventional Commits:

```text
feat: add grave partial search
fix: prevent duplicate sync mutation
docs: document reservation transaction
test: add concurrent reservation case
refactor: extract plot repository
```

## Pull Request

PR minimal menjelaskan:

- perubahan;
- alasan;
- cara test;
- screenshot untuk UI;
- migration impact bila ada.

## Rule

- jangan commit `.env`;
- jangan commit secret;
- migration tidak diedit setelah sudah dipakai bersama; buat migration baru;
- schema/API breaking change harus update docs.
