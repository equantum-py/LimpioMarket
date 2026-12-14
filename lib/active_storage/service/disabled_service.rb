# Keep the catalog readable without allowing ephemeral uploads.
class ActiveStorage::Service::DisabledService < ActiveStorage::Service
  def upload(*)
    raise ActiveStorage::Error, "Remote storage is not configured"
  end
end
