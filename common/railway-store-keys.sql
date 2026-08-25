-- Run by railway-bootstrap.sh from the directory holding the freshly generated
-- keys. Backtick expansion is psql's own, so the files are read relative to
-- psql's working directory.
\set master `cat master.key`
\set jwtpriv `cat private_ec256.key`
\set jwtpub `cat public_ec256.key`
\set cookies `cat cookie_secrets`

INSERT INTO railway_hatchet_bootstrap (
  id, master_keyset, jwt_private_keyset, jwt_public_keyset, cookie_secrets
) VALUES (
  'default', :'master', :'jwtpriv', :'jwtpub', :'cookies'
) ON CONFLICT (id) DO NOTHING;
