-- Synthetic coordinates and fictional records; these profiles are not Auth accounts.
INSERT INTO users(id, email, full_name, role) VALUES
  ('30000000-0000-4000-8000-000000000001', 'user@example.invalid', 'Pemohon Demo', 'user'),
  ('30000000-0000-4000-8000-000000000002', 'officer@example.invalid', 'Petugas Demo', 'officer'),
  ('30000000-0000-4000-8000-000000000003', 'admin@example.invalid', 'Admin Demo', 'admin')
ON CONFLICT DO NOTHING;

INSERT INTO cemeteries(id, name, address, location, service_hours) VALUES
  ('10000000-0000-4000-8000-000000000001', 'Demo Cemetery Campus',
   'Area simulasi; koordinat sintetis, bukan lokasi kampus sebenarnya.',
   ST_SetSRID(ST_MakePoint(106.8, -6.2), 4326)::geography, '{"note":"Data demo sintetis"}')
ON CONFLICT DO NOTHING;

INSERT INTO zones(id, cemetery_id, name)
SELECT ('11000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
  '10000000-0000-4000-8000-000000000001', 'Zone ' || chr(64 + n)
FROM generate_series(1, 2) n ON CONFLICT DO NOTHING;

INSERT INTO blocks(id, zone_id, cemetery_id, code, name)
SELECT ('12000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
  ('11000000-0000-4000-8000-' || lpad(((n + 1) / 2)::text, 12, '0'))::uuid,
  '10000000-0000-4000-8000-000000000001',
  chr(64 + (n + 1) / 2) || ((n - 1) % 2 + 1),
  'Blok ' || chr(64 + (n + 1) / 2) || ((n - 1) % 2 + 1)
FROM generate_series(1, 4) n ON CONFLICT DO NOTHING;

INSERT INTO plots(id, block_id, plot_number, location, status)
SELECT ('13000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
  ('12000000-0000-4000-8000-' || lpad(((n - 1) / 8 + 1)::text, 12, '0'))::uuid,
  chr(65 + (n - 1) / 16) || ((n - 1) / 8 % 2 + 1) || '-' || lpad((((n - 1) % 8) + 1)::text, 2, '0'),
  ST_SetSRID(ST_MakePoint(106.8 + ((n - 1) % 8) * 0.00002,
    -6.2 + ((n - 1) / 8) * 0.00003), 4326)::geography,
  (CASE WHEN (n - 1) % 8 < 3 THEN 'OCCUPIED'
    WHEN n IN (4, 12) THEN 'RESERVED'
    WHEN n IN (7, 15) THEN 'RESTRICTED'
    WHEN n IN (8, 16) THEN 'INACTIVE'
    ELSE 'AVAILABLE' END)::plot_status
FROM generate_series(1, 32) n ON CONFLICT DO NOTHING;

INSERT INTO graves(id, plot_id, deceased_name, burial_date)
SELECT ('14000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
  ('13000000-0000-4000-8000-' || lpad((((n - 1) / 3) * 8 + (n - 1) % 3 + 1)::text, 12, '0'))::uuid,
  (ARRAY['Siti Demo', 'Ahmad Contoh', 'Budi Simulasi', 'Siti Contoh',
    'Dewi Demo', 'Rina Simulasi', 'Hasan Contoh', 'Maya Demo',
    'Rudi Simulasi', 'Nina Contoh', 'Dimas Demo', 'Lina Simulasi'])[n],
  DATE '2025-01-01' + n
FROM generate_series(1, 12) n ON CONFLICT DO NOTHING;

INSERT INTO applications(id, applicant_user_id, cemetery_id, block_id, status,
  applicant_name, nik, phone, address, submitted_at, reviewed_by, reviewed_at)
SELECT ('15000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
  '30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001',
  ('12000000-0000-4000-8000-' || lpad((CASE WHEN n = 2 THEN 2 ELSE 1 END)::text, 12, '0'))::uuid,
  (ARRAY['UNDER_REVIEW', 'APPROVED', 'DRAFT', 'REJECTED'])[n]::application_status,
  'Pemohon Demo', '0000000000000000', '0000000000', 'Alamat dummy, bukan data pribadi',
  CASE WHEN n <> 3 THEN TIMESTAMPTZ '2025-02-01 00:00:00+00' END,
  CASE WHEN n IN (2, 4) THEN '30000000-0000-4000-8000-000000000003'::uuid END,
  CASE WHEN n IN (2, 4) THEN TIMESTAMPTZ '2025-02-02 00:00:00+00' END
FROM generate_series(1, 4) n ON CONFLICT DO NOTHING;

INSERT INTO reservations(id, application_id, plot_id, block_id)
SELECT ('16000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
  ('15000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
  ('13000000-0000-4000-8000-' || lpad((4 + (n - 1) * 8)::text, 12, '0'))::uuid,
  ('12000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
FROM generate_series(1, 2) n ON CONFLICT DO NOTHING;
