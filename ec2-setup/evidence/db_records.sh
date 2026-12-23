#!/bin/bash
echo "\$ docker exec a3-mysql mysql -u appuser -p***** studentdb -e 'SELECT ... FROM students'"
sudo docker exec a3-mysql sh -c 'mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" -e "SELECT id, name, registration, created_at FROM students ORDER BY id; SELECT COUNT(*) AS total_records FROM students;"' 2>/dev/null
echo; echo "\$ docker exec a3-web env | grep DB_  (password masked)"; sudo docker exec a3-web env | grep ^DB_ | sed 's/PASSWORD=.*/PASSWORD=*****/'
