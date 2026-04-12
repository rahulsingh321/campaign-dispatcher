FactoryBot.define do
  factory :campaign_recipient do
    association :campaign
    association :contact
    status { :queued }
  end
end
