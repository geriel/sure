# The net worth card's figures over one range, loaded into the card's frame on
# the home. The range belongs to the card: it is not the dashboard's period,
# and choosing one here saves nothing.
class NetWorthsController < ApplicationController
  def show
    return redirect_to root_path unless turbo_frame_request?

    @range = params[:range].presence_in(NetWorthsHelper::NET_WORTH_RANGES.keys) || NetWorthsHelper::DEFAULT_NET_WORTH_RANGE
  end
end
