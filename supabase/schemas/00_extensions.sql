-- Extensions the schema depends on. pgcrypto ships with the local stack,
-- but declare it so the adoption check never trips. Always pin the
-- extensions schema: an unqualified create makes pg-delta want
-- ALTER EXTENSION .. SET SCHEMA public on every sync. A DML statement here
-- would be an error; extensions only.

create extension if not exists "pgcrypto" with schema extensions;
