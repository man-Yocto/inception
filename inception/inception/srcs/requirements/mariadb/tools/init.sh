#!/bin/sh
set -e

DATADIR=/var/lib/mysql
SOCKET=/run/mysqld/mysqld.sock
DONE_FLAG="$DATADIR/.init_done"

ROOT_PASS=$(cat /run/secrets/db_root_password)
USER_PASS=$(cat /run/secrets/db_password)

mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld
chown -R mysql:mysql "$DATADIR"

# empty volume -> create the system tables
if [ ! -d "$DATADIR/mysql" ]; then
    rm -f "$DONE_FLAG"
    mariadb-install-db --user=mysql --datadir="$DATADIR" --skip-test-db > /dev/null
fi

# first start of this volume -> create the wordpress database and its user
if [ ! -f "$DONE_FLAG" ]; then
    # temporary server: unix socket only, nobody can reach it from the network
    mariadbd --user=mysql --skip-networking --socket="$SOCKET" &
    tmp_pid=$!

    tries=0
    until mariadb-admin --socket="$SOCKET" ping > /dev/null 2>&1; do
        tries=$((tries + 1))
        if [ "$tries" -ge 30 ]; then
            echo "mariadb: temporary server did not start" >&2
            exit 1
        fi
        sleep 1
    done

    mariadb --socket="$SOCKET" <<SQL
DROP DATABASE IF EXISTS test;
DROP USER IF EXISTS ''@'localhost';
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${USER_PASS}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${ROOT_PASS}';
FLUSH PRIVILEGES;
SQL
    touch "$DONE_FLAG"

    mariadb-admin --socket="$SOCKET" -uroot -p"$ROOT_PASS" shutdown
    wait "$tmp_pid"
fi

# the real server becomes PID 1 (exec replaces this shell)
exec mariadbd --user=mysql
