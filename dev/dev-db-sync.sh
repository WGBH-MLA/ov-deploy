SOURCE_DB_URL="postgresql://$SOURCE_DB_USER:$SOURCE_DB_PASSWORD@$SOURCE_DB_HOST:5432"
DEST_DB_URL="postgresql://$DB_USER:$DB_PASSWORD@$DB_HOST:$DB_PORT"

MAX_RETRIES=5
# Check if the source database is ready
until pg_isready -h "$SOURCE_DB_HOST" -p 5432 -U "$SOURCE_DB_USER"; do
  if [ $((MAX_RETRIES--)) -eq 0 ]; then
    >&2 echo "Error: PostgreSQL host ${SOURCE_DB_HOST} is not ready after multiple attempts. Exiting..."
    exit 1
  fi
  echo "Waiting for PostgreSQL host ${SOURCE_DB_HOST} to be ready..."
  sleep 5
done
echo "PostgreSQL host ${SOURCE_DB_HOST} is ready."

# Check if the database exists by attempting to connect
MESSAGE=$(psql "$DEST_DB_URL/$DB_NAME" -c '\q' 2>&1 > /dev/null)

if [ $? -ne 0 ]; then
  echo "Error: Failed to connect to $DB_NAME. Message: $MESSAGE"
  exit 1
fi
echo "Connected to $DB_NAME successfully."

echo "Attempting to dump | restore from $SOURCE_DB_NAME to $DB_NAME..."
pg_dump -Fc "$SOURCE_DB_URL/$SOURCE_DB_NAME" | pg_restore --no-owner --clean --if-exists -d "$DEST_DB_URL/$DB_NAME" &&\
echo "Database $DB_NAME synced successfully!" &&\
exit 0 || {
  >&2 echo "Failed to create or restore the database."
  exit 1
}
