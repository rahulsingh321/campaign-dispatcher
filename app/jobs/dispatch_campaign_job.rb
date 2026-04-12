class DispatchCampaignJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  def perform(campaign)
    Campaigns::Dispatch.new(campaign).call
  end
end
