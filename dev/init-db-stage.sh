DB_URL="postgresql://$DB_USER:$DB_PASSWORD@$DB_HOST:$DB_PORT"
export "PGPASSWORD=$DB_PASSWORD"

MAX_RETRIES=5
# Check if the database is ready
until pg_isready -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER"; do
  if [ $((MAX_RETRIES--)) -eq 0 ]; then
    >&2 echo "Error: PostgreSQL is not ready after multiple attempts. Exiting..."
    exit 1
  fi
  echo "Waiting for PostgreSQL to be ready..."
  sleep 5
done

# Check if the database exists by attempting to connect
MESSAGE=$(psql "$DB_URL/$DB_NAME" -c '\q' 2>&1 > /dev/null)

if [ $? -ne 0 ]; then
  echo "Error: Failed to connect to the database. Message: $MESSAGE"
  exit 1
fi

# Check if the database is already initialized by looking for a page
PAGE_CHECK=$(psql "$DB_URL/$DB_NAME" -t -c "SELECT EXISTS(SELECT 1 FROM wagtailcore_page);")

if [[ "$PAGE_CHECK" =~ "t" ]]; then
  echo "Database $DB_NAME is already initialized."
  exit 0
fi

echo "Attempting to dump | restore into the new database..." &&\
pg_dump "$DB_URL/$SOURCE_DB_NAME" | psql "$DB_URL/$DB_NAME" &&\
echo "Database $DB_NAME created and restored successfully!" &&\
exit 0 || {
  >&2 echo "Failed to create or restore the database."
  exit 1
}
