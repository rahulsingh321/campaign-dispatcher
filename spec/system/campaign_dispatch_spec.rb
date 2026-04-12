require "rails_helper"

RSpec.describe "Campaign dispatch live updates", type: :system, js: true do
  around do |example|
    original_queue_adapter = ActiveJob::Base.queue_adapter

    # The job is enqueued from the app server thread, so inline execution keeps
    # the Turbo-driven assertions deterministic within the system example.
    ActiveJob::Base.queue_adapter = :inline

    example.run
  ensure
    ActiveJob::Base.queue_adapter = original_queue_adapter
  end

  it "updates the campaign progress and recipient statuses without a page refresh" do
    allow(Campaigns::DeliverySimulation).to receive(:call) do |campaign_recipient|
      campaign_recipient
    end

    visit root_path

    fill_in "Title", with: "Live system campaign"
    fill_in "Recipients", with: <<~RECIPIENTS
      Jane Doe,jane@example.com
      John Smith,john@example.com
    RECIPIENTS

    click_button "Create campaign"

    expect(page).to have_text("Campaign created successfully.")
    expect(page).to have_text("Live system campaign")

    campaign = Campaign.order(:id).last

    connect_turbo_cable_stream_sources

    expect(page).to have_css("turbo-cable-stream-source", visible: false)
    expect(page).to have_button("Send campaign")

    click_button "Send campaign"

    expect(page).to have_text("Campaign dispatch started.")

    within("##{ActionView::RecordIdentifier.dom_id(campaign, :progress)}") do
      expect(page).to have_text("Campaign complete")
      expect(page).to have_text("2 of 2 recipients processed")
      expect(page).to have_text("100%")
      expect(page).to have_text("QUEUED 0")
      expect(page).to have_text("SENT 2")
      expect(page).to have_text("FAILED 0")
    end

    expect(page).to have_no_button("Send campaign")
    expect(page).to have_text("jane@example.com")
    expect(page).to have_text("john@example.com")

    within("##{ActionView::RecordIdentifier.dom_id(campaign, :recipients)}") do
      expect(page).to have_text("SENT", count: 2)
    end
  end
end
