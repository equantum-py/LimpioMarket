module Seller
  class HelpController < ApplicationController
    before_action :authenticate_user!
    def index
      head :forbidden unless current_user.seller?
    end
  end
end
