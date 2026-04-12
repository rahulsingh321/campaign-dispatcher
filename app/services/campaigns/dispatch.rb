require "action_view/record_identifier"

module Campaigns
  class Dispatch
    include ActionView::RecordIdentifier

    def initialize(campaign)
      @campaign = campaign
    end

    def call
      if queued_campaign_recipients.none?
        finalize_campaign
        return campaign
      end

      unless campaign.processing?
        campaign.processing!
        broadcast_progress_update
      end

      queued_campaign_recipients.find_each do |campaign_recipient|
        dispatch_recipient(campaign_recipient)
      end

      finalize_campaign
      campaign
    end

    private

    attr_reader :campaign

    def queued_campaign_recipients
      campaign.campaign_recipients.queued.includes(:contact)
    end

    def finalize_campaign
      return unless campaign.reload.campaign_recipients.queued.none?
      return if campaign.completed?

      campaign.completed!
      broadcast_progress_update
    end

    def broadcast_progress_update
      campaign.broadcast_replace_to(
        campaign,
        target: dom_id(campaign, :progress),
        partial: "campaigns/campaign_progress",
        locals: { campaign: campaign }
      )
    end

    def broadcast_recipient_update(campaign_recipient)
      campaign_recipient.broadcast_replace_to(
        campaign,
        target: dom_id(campaign_recipient),
        partial: "campaigns/campaign_recipient",
        locals: { campaign_recipient: campaign_recipient }
      )
    end

    def dispatch_recipient(campaign_recipient)
      Campaigns::DeliverySimulation.call(campaign_recipient)
      campaign_recipient.sent!
    rescue StandardError => error
      campaign_recipient.failed!
      Rails.logger.warn(
        "Dispatch failed for CampaignRecipient##{campaign_recipient.id}: #{error.class} #{error.message}"
      )
    ensure
      broadcast_recipient_update(campaign_recipient.reload)
      broadcast_progress_update
    end
  end
end
