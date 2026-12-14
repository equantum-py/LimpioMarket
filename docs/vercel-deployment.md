# LimpioMarket — Vercel
Import main from GitHub using Container runtime (Dockerfile.vercel). No local server required.
Before deploying, configure DATABASE_URL (external PostgreSQL with TLS), SECRET_KEY_BASE (random secret), APP_HOST, REDIS_URL, S3_ENDPOINT, S3_REGION, S3_BUCKET, S3_ACCESS_KEY_ID, S3_SECRET_ACCESS_KEY.
Run database migrations once from a trusted release environment using bundle exec rails db:migrate with RAILS_ENV=production; do not run migrations on every HTTP container startup. For an empty database use db:prepare. Never expose credentials in Git.
HTTP container is stateless; Sidekiq needs a separate worker and Redis. Verify costs before activating paid resources. Verify authentication, storage, catalog, and checkout before public launch.

## Production checks
- Keep SECRET_KEY_BASE stable across releases. The dummy secret is scoped to asset compilation.
- DATABASE_URL must specify a remote PostgreSQL host, database and explicit user. Require TLS, prefer verify-full with the provider CA. For Supabase use the session pooler on 5432 with the project-qualified user. Only for transaction pooling set DB_PREPARED_STATEMENTS=false. Use a session connection for migrations.
- Size RAILS_MAX_THREADS against the aggregate database limit across all replicas. Puma and the Rails pool default to five per instance.
- A 503 with DATABASE_URL missing in logs indicates a configuration failure. Check database connectivity and db:migrate:status before accepting a release. Never load schema.rb over an existing database.
- Until the private S3 bucket is configured, the service rejects uploads and storage routes are off. Enable only after checking file validation, signed access, background processing and persistence. No local production fallback.
- Validate GET / and /users/sign_in over HTTPS, fingerprinted assets, login and logout. Verify the running commit and logs after each deployment. A successful image build alone is insufficient.
