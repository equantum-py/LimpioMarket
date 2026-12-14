require "test_helper"
require_relative "../../config/vercel_database"

class VercelDatabaseTest < ActiveSupport::TestCase
  test "only the deployment runtime uses the project transaction endpoint" do
    url = "postgresql://limpiomarket_app.tiqvcxasaqboxyydwzhz:example%40test@aws-0-sa-east-1.pooler.supabase.com:5432/postgres?schema_search_path=market"
    env = {"DATABASE_URL" => url}
    VercelDatabase.configure(env)
    assert_equal url, env["DATABASE_URL"]
    env["VERCEL_GIT_COMMIT_SHA"] = "test"
    VercelDatabase.configure(env)
    uri = URI.parse(env["DATABASE_URL"])
    assert_equal URI.parse(url).userinfo, uri.userinfo
    assert_equal 6543, uri.port
    assert_equal "false", URI.decode_www_form(uri.query).to_h["prepared_statements"]
    assert_equal "require", URI.decode_www_form(uri.query).to_h["sslmode"]
    assert_equal "market", URI.decode_www_form(uri.query).to_h["schema_search_path"]
  end
end
