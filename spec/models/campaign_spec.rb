require "rails_helper"

RSpec.describe Campaign, type: :model do
  describe "validations" do
    it "requires a title" do
      campaign = build(:campaign, title: nil)

      expect(campaign).not_to be_valid
      expect(campaign.errors[:title]).to include("can't be blank")
    end
  end

  describe "associations" do
    it "destroys campaign recipients but keeps reusable contacts" do
      campaign_recipient = create(:campaign_recipient)
      contact = campaign_recipient.contact

      expect { campaign_recipient.campaign.destroy }.to change(CampaignRecipient, :count).by(-1)

      expect(Contact.exists?(contact.id)).to be(true)
    end
  end

  describe "#recipient progress helpers" do
    it "returns counts and percentage from campaign recipients" do
      campaign = create(:campaign)

      create(:campaign_recipient, campaign:, status: :queued)
      create(:campaign_recipient, campaign:, status: :queued)
      create(:campaign_recipient, campaign:, status: :sent)
      create(:campaign_recipient, campaign:, status: :failed)

      expect(campaign.total_recipients_count).to eq(4)
      expect(campaign.queued_recipients_count).to eq(2)
      expect(campaign.sent_recipients_count).to eq(1)
      expect(campaign.failed_recipients_count).to eq(1)
      expect(campaign.processed_recipients_count).to eq(2)
      expect(campaign.progress_percentage).to eq(50)
    end

    it "returns zero progress when there are no recipients" do
      campaign = create(:campaign)

      expect(campaign.progress_percentage).to eq(0)
    end
  end
end
