module Campaigns
  class Dispatch
    def initialize(campaign)
      @campaign = campaign
    end

    def call
      return campaign if queued_campaign_recipients.none?

      campaign.processing! unless campaign.processing?

      queued_campaign_recipients.find_each do |campaign_recipient|
        dispatch_recipient(campaign_recipient)
      end

      campaign.completed! if campaign.reload.campaign_recipients.queued.none?
      campaign
    end

    private

    attr_reader :campaign

    def queued_campaign_recipients
      campaign.campaign_recipients.queued.includes(:contact)
    end

    def dispatch_recipient(campaign_recipient)
      Campaigns::DeliverySimulation.call(campaign_recipient)
      campaign_recipient.sent!
    rescue StandardError => error
      campaign_recipient.failed!
      Rails.logger.warn(
        "Dispatch failed for CampaignRecipient##{campaign_recipient.id}: #{error.class} #{error.message}"
      )
    end
  end
end
