require "rails_helper"

RSpec.describe CampaignRecipient, type: :model do
  describe "validations" do
    it "requires a unique contact per campaign" do
      campaign = create(:campaign)
      contact = create(:contact)

      create(:campaign_recipient, campaign:, contact:)
      duplicate = build(:campaign_recipient, campaign:, contact:)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:contact_id]).to include("has already been taken")
    end

    it "allows the same contact to be used in another campaign" do
      contact = create(:contact)

      create(:campaign_recipient, campaign: create(:campaign), contact:)
      other_assignment = build(:campaign_recipient, campaign: create(:campaign), contact:)

      expect(other_assignment).to be_valid
    end
  end

  describe "delegation" do
    it "exposes the contact name and email" do
      campaign_recipient = create(:campaign_recipient, contact: create(:contact, name: "Jane", email: "jane@example.com"))

      expect(campaign_recipient.name).to eq("Jane")
      expect(campaign_recipient.email).to eq("jane@example.com")
    end
  end
end
