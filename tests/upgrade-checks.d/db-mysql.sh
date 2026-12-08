#!/bin/bash
# db-mysql.sh: the MariaDB checks of the upgrade test (decision 0090), run
# inside the node: a login of the account admin with the db secret over TCP
# (read from /etc/keel/secrets/db_password, never printed), then a write
# and its read back as root on the socket, in a scratch database that the
# check removes. Each line: pass|fail, check, detail.
r() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
# the client warns on stderr that it does not verify the server's
# certificate on 127.0.0.1 ("--ssl-verify-server-cert is disabled"): the
# warning is not a result, so a line that starts with WARNING: is dropped
got=$(MYSQL_PWD="$(cat /etc/keel/secrets/db_password)" mysql --protocol=TCP -h 127.0.0.1 -u admin -N -e 'SELECT 1' 2>&1 | grep -v '^WARNING: ')
[ "$got" = 1 ] && r pass login "admin over TCP" || r fail login "admin over TCP: ${got:0:80}"
v="keel-upgrade-check-$(date +%s)-$$"
got=$(mysql -N -e "CREATE DATABASE IF NOT EXISTS keel_upgrade_check;
CREATE TABLE keel_upgrade_check.t (v VARCHAR(64) PRIMARY KEY);
INSERT INTO keel_upgrade_check.t VALUES ('$v');
SELECT v FROM keel_upgrade_check.t;" 2>&1)
[ "$got" = "$v" ] && r pass write "insert and read back" || r fail write "${got:0:80}"
mysql -e 'DROP DATABASE IF EXISTS keel_upgrade_check' 2>&1 && r pass write-cleanup "dropped" || r fail write-cleanup "cannot drop keel_upgrade_check"
