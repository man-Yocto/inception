#!/bin/sh
set -e

DATADIR=/var/lib/mysql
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
    # Bootstrap reads SQL from stdin synchronously without opening a listener.
    mariadbd --user=mysql --bootstrap --skip-networking <<SQL
FLUSH PRIVILEGES;
DROP USER IF EXISTS ''@'localhost';
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${USER_PASS}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${ROOT_PASS}';
SQL
    touch "$DONE_FLAG"
fi

# the real server becomes PID 1 (exec replaces this shell)
exec mariadbd --user=mysql --port="$DB_PORT"
