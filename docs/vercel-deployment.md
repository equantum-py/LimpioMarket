# LimpioMarket — Vercel
Import main from GitHub using Container runtime (Dockerfile.vercel). No local server required.
Before deploying, configure DATABASE_URL (external PostgreSQL with TLS), SECRET_KEY_BASE (random secret), APP_HOST, REDIS_URL, S3_ENDPOINT, S3_REGION, S3_BUCKET, S3_ACCESS_KEY_ID, S3_SECRET_ACCESS_KEY.
Run database migrations once from a trusted release environment using bundle exec rails db:migrate with RAILS_ENV=production; do not run migrations on every HTTP container startup. For an empty database use db:prepare. Never expose credentials in Git.
HTTP container is stateless; Sidekiq needs a separate worker and Redis. Verify costs before activating paid resources. Verify authentication, storage, catalog, and checkout before public launch.
