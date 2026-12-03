CREATE TABLE cemetery_assignments (
  user_id uuid NOT NULL REFERENCES users(id),
  cemetery_id uuid NOT NULL REFERENCES cemeteries(id),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, cemetery_id)
);
CREATE INDEX idx_assignments_cemetery ON cemetery_assignments(cemetery_id) WHERE is_active;
