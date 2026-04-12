module Campaigns
  class StartDispatch
    def initialize(campaign)
      @campaign = campaign
    end

    def call
      return false unless campaign.dispatchable?

      campaign.processing!
      DispatchCampaignJob.perform_later(campaign)
      true
    end

    private

    attr_reader :campaign
  end
end
