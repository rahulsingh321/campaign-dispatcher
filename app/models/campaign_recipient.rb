class CampaignRecipient < ApplicationRecord
  belongs_to :campaign
  belongs_to :contact

  enum :status, { queued: 0, sent: 1, failed: 2 }, default: :queued, validate: true

  validates :contact_id, uniqueness: { scope: :campaign_id }

  delegate :email, :name, to: :contact
end
