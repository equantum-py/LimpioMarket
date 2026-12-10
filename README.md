# LimpioMarket
Rails 8.1 / PostgreSQL. Phase 01 implementation candidate, not production-ready.
Run bundle install, RAILS_ENV=test bin/rails db:prepare and bin/rails test.
CI uses PostgreSQL 16 and Ruby 3.4 and exports the generated schema. Do not mark phase complete until CI passes and generated schema is committed.
Checkout currently supports pickup and cash on delivery only. Commission is rounded to nearest PYG. Composite foreign keys enforce tenant consistency. UI, remote storage, Redis configuration and payment integrations remain pending.
