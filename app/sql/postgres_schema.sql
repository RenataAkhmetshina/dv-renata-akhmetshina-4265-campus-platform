\set ON_ERROR_STOP on
SET ROLE admin;

CREATE TABLE IF NOT EXISTS items (
    id              SERIAL PRIMARY KEY,
    title           VARCHAR(200) NOT NULL,
    description     TEXT NOT NULL,
    created_at      TIMESTAMP WITHOUT TIME ZONE NOT NULL,
    attachment_key  VARCHAR(300),
    attachment_name VARCHAR(200),
    attachment_type VARCHAR(100)
);

GRANT SELECT, INSERT, UPDATE, DELETE ON items TO app_rw;
GRANT USAGE, SELECT ON SEQUENCE items_id_seq TO app_rw;
GRANT SELECT ON items TO app_ro;

RESET ROLE;
