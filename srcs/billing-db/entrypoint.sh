#!/bin/sh
set -eu

: "${POSTGRES_DB:?POSTGRES_DB is required}"
: "${POSTGRES_USER:?POSTGRES_USER is required}"
: "${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}"

PG_BIN="/usr/lib/postgresql/15/bin"
PGDATA="${PGDATA:-/var/lib/postgresql/data}"

mkdir -p "$PGDATA" /run/postgresql
chown -R postgres:postgres "$PGDATA" /run/postgresql
chmod 700 "$PGDATA"

if [ ! -s "$PGDATA/PG_VERSION" ]; then
    su -s /bin/sh postgres -c "$PG_BIN/initdb -D '$PGDATA'"
    printf "\nlisten_addresses = '*'\n" >> "$PGDATA/postgresql.conf"
    printf "host all all all scram-sha-256\n" >> "$PGDATA/pg_hba.conf"

    su -s /bin/sh postgres -c "$PG_BIN/pg_ctl -D '$PGDATA' -w start"
    psql -v ON_ERROR_STOP=1 --username postgres <<SQL
CREATE USER "$POSTGRES_USER" WITH PASSWORD '$POSTGRES_PASSWORD';
CREATE DATABASE "$POSTGRES_DB" OWNER "$POSTGRES_USER";
GRANT ALL PRIVILEGES ON DATABASE "$POSTGRES_DB" TO "$POSTGRES_USER";
SQL
    su -s /bin/sh postgres -c "$PG_BIN/pg_ctl -D '$PGDATA' -m fast -w stop"
fi

exec su -s /bin/sh postgres -c "$PG_BIN/postgres -D '$PGDATA'"
