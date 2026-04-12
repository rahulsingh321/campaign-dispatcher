class Contact < ApplicationRecord
  has_many :campaign_recipients, dependent: :destroy
  has_many :campaigns, through: :campaign_recipients

  before_validation :normalize_email

  validates :name, presence: true
  validates :email, presence: true,
    format: { with: URI::MailTo::EMAIL_REGEXP },
    uniqueness: { case_sensitive: false }

  private

  def normalize_email
    self.email = email.to_s.strip.downcase.presence
  end
end
