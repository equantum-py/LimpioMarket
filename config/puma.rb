max_threads = Integer(ENV.fetch("RAILS_MAX_THREADS", "5"))
threads 1, max_threads
port Integer(ENV.fetch("PORT", "3000"))
