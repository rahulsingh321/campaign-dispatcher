require "rails_helper"

RSpec.describe DispatchCampaignJob, type: :job do
  describe "#perform" do
    it "marks queued recipients as sent and completes the campaign" do
      campaign = create(:campaign)
      first_recipient = create(:campaign_recipient, campaign:)
      second_recipient = create(:campaign_recipient, campaign:)
      observed_campaign_statuses = []

      allow(Campaigns::DeliverySimulation).to receive(:call) do |campaign_recipient|
        observed_campaign_statuses << campaign_recipient.campaign.reload.status
      end

      described_class.perform_now(campaign)

      expect(observed_campaign_statuses).to all(eq("processing"))
      expect(campaign.reload).to be_completed
      expect(first_recipient.reload).to be_sent
      expect(second_recipient.reload).to be_sent
    end

    it "marks a failing recipient as failed and continues dispatching the rest" do
      campaign = create(:campaign)
      sent_recipient = create(:campaign_recipient, campaign:)
      failing_recipient = create(:campaign_recipient, campaign:)

      allow(Campaigns::DeliverySimulation).to receive(:call) do |campaign_recipient|
        raise StandardError, "simulated provider failure" if campaign_recipient.id == failing_recipient.id
      end

      described_class.perform_now(campaign)

      expect(campaign.reload).to be_completed
      expect(sent_recipient.reload).to be_sent
      expect(failing_recipient.reload).to be_failed
    end

    it "only processes queued recipients and becomes a no-op on rerun" do
      campaign = create(:campaign)
      already_sent = create(:campaign_recipient, campaign:, status: :sent)
      already_failed = create(:campaign_recipient, campaign:, status: :failed)
      queued_recipient = create(:campaign_recipient, campaign:)
      processed_recipient_ids = []

      allow(Campaigns::DeliverySimulation).to receive(:call) do |campaign_recipient|
        processed_recipient_ids << campaign_recipient.id
      end

      described_class.perform_now(campaign)

      expect(campaign.reload).to be_completed
      expect(already_sent.reload).to be_sent
      expect(already_failed.reload).to be_failed
      expect(queued_recipient.reload).to be_sent
      expect(processed_recipient_ids).to eq([ queued_recipient.id ])

      described_class.perform_now(campaign.reload)

      expect(processed_recipient_ids).to eq([ queued_recipient.id ])
    end

    it "completes a processing campaign with no queued recipients on retry" do
      campaign = create(:campaign, status: :processing)
      create(:campaign_recipient, campaign:, status: :sent)
      create(:campaign_recipient, campaign:, status: :failed)

      allow(Campaigns::DeliverySimulation).to receive(:call)

      described_class.perform_now(campaign)

      expect(campaign.reload).to be_completed
      expect(Campaigns::DeliverySimulation).not_to have_received(:call)
    end
  end
end
