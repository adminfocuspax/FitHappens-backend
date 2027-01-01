# export-user-data

Full user data export (JSON). Feeds the Backup section the roadmap lists as
open: the frontend downloads this file as the export and re-imports it
through the normal sync upserts.

Read-only by design: there is no bulk import endpoint, so a bad file can
never overwrite the server in one shot. Simple CRUD stays on PostgREST+RLS;
this function exists only because an export spans every table in one
authenticated response.
