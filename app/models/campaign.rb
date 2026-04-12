class Campaign < ApplicationRecord
  attr_accessor :recipient_list

  has_many :campaign_recipients, dependent: :destroy
  has_many :contacts, through: :campaign_recipients

  enum :status, { pending: 0, processing: 1, completed: 2 }, default: :pending, validate: true

  validates :title, presence: true

  def total_recipients_count
    campaign_recipients.count
  end

  def queued_recipients_count
    campaign_recipients.queued.count
  end

  def sent_recipients_count
    campaign_recipients.sent.count
  end

  def failed_recipients_count
    campaign_recipients.failed.count
  end

  def processed_recipients_count
    sent_recipients_count + failed_recipients_count
  end

  def progress_percentage
    return 0 if total_recipients_count.zero?

    ((processed_recipients_count.to_f / total_recipients_count) * 100).round
  end

  def dispatchable?
    pending? && campaign_recipients.queued.exists?
  end
end
