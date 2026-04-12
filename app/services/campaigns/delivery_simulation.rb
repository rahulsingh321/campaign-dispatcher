module Campaigns
  class DeliverySimulation
    DELAY_RANGE = 1..3

    def self.call(campaign_recipient)
      new(campaign_recipient).call
    end

    def initialize(campaign_recipient, delay_range: DELAY_RANGE)
      @campaign_recipient = campaign_recipient
      @delay_range = delay_range
    end

    def call
      sleep(rand(delay_range))
      campaign_recipient
    end

    private

    attr_reader :campaign_recipient, :delay_range
  end
end
