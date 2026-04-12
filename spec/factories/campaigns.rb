FactoryBot.define do
  factory :campaign do
    sequence(:title) { |n| "Campaign #{n}" }
    status { :pending }
  end
end
