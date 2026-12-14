require "uri"

# Only Vercel runtime containers use Supavisor transaction mode. Keep migration
# runners on session connections for advisory locks. The database role has
# search_path=market in PostgreSQL, independent of session SET commands.
module VercelDatabase
  def self.configure(env)
    return unless env["VERCEL_GIT_COMMIT_SHA"].present? && env["DATABASE_URL"].present?
    uri = URI.parse(env.fetch("DATABASE_URL"))
    return unless uri.host&.end_with?(".pooler.supabase.com") && [5432, 6543].include?(uri.port)
    return unless uri.user == "limpiomarket_app.tiqvcxasaqboxyydwzhz"
    # Keep the original encoded authority intact. URI serialization can omit userinfo.
    base = env.fetch("DATABASE_URL").split("?", 2).first.sub("@#{uri.host}:5432/", "@#{uri.host}:6543/")
    options = URI.decode_www_form(uri.query.to_s).to_h
    options.merge!("sslmode" => "require", "prepared_statements" => "false", "advisory_locks" => "false")
    env["DATABASE_URL"] = "#{base}?#{URI.encode_www_form(options)}"
  rescue URI::InvalidURIError
    raise ArgumentError, "Invalid database connection configuration", cause: nil
  end
end
