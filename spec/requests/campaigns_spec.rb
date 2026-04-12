require "rails_helper"

RSpec.describe "Campaigns", type: :request do
  describe "GET /" do
    it "renders the dashboard" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Launch a review request campaign in one clean pass.")
    end
  end

  describe "POST /campaigns" do
    it "creates a campaign with queued recipients" do
      expect do
        post campaigns_path, params: {
          campaign: {
            title: "Spring feedback round",
            recipient_list: "Jane Doe,jane@example.com\nJohn Smith,john@example.com"
          }
        }
      end.to change(Campaign, :count).by(1)
        .and change(Contact, :count).by(2)
        .and change(CampaignRecipient, :count).by(2)

      campaign = Campaign.last

      expect(response).to redirect_to(campaign_path(campaign))

      follow_redirect!

      expect(response.body).to include("Campaign created successfully.")
      expect(response.body).to include("Spring feedback round")
      expect(response.body).to include(%(id="#{ActionView::RecordIdentifier.dom_id(campaign, :progress)}"))
      expect(campaign.campaign_recipients.map(&:status)).to all(eq("queued"))
      expect(campaign.contacts.order(:email).pluck(:email)).to eq(%w[jane@example.com john@example.com])
    end

    it "reuses an existing contact by email" do
      existing_contact = create(:contact, name: "Existing Contact", email: "jane@example.com")

      expect do
        post campaigns_path, params: {
          campaign: {
            title: "Existing contact campaign",
            recipient_list: "Jane Changed,jane@example.com\nJohn Smith,john@example.com"
          }
        }
      end.to change(Campaign, :count).by(1)
        .and change(Contact, :count).by(1)
        .and change(CampaignRecipient, :count).by(2)

      expect(existing_contact.reload.name).to eq("Existing Contact")
    end

    it "renders validation errors for invalid recipient input" do
      expect do
        post campaigns_path, params: {
          campaign: {
            title: "Broken campaign",
            recipient_list: "Jane Doe\nJohn Smith,not-an-email"
          }
        }
      end.not_to change(Campaign, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Recipient list Line 1 must use the format Name,email@example.com")
      expect(response.body).to include("Recipient list Line 2 email is invalid")
    end
  end

  describe "GET /campaigns/:id" do
    it "shows the created campaign and its recipients" do
      campaign = create(:campaign, title: "Autumn campaign")
      create(:campaign_recipient, campaign:, contact: create(:contact, name: "Jamie Doe", email: "jamie@example.com"))

      get campaign_path(campaign)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Autumn campaign")
      expect(response.body).to include("Jamie Doe")
      expect(response.body).to include("jamie@example.com")
      expect(response.body).to include("Back to campaigns")
      expect(response.body).to include("Send campaign")
      expect(response.body).to include(%(id="#{ActionView::RecordIdentifier.dom_id(campaign, :progress)}"))
      expect(response.body).to include(%(id="#{ActionView::RecordIdentifier.dom_id(campaign.campaign_recipients.first)}"))
      expect(response.body).to include("turbo-cable-stream-source")
    end
  end

  describe "POST /campaigns/:id/dispatch" do
    it "marks the campaign as processing and enqueues dispatch" do
      campaign = create(:campaign)
      create(:campaign_recipient, campaign:)

      expect do
        post dispatch_campaign_path(campaign)
      end.to have_enqueued_job(DispatchCampaignJob).with(campaign)

      expect(response).to redirect_to(campaign_path(campaign))
      expect(campaign.reload).to be_processing

      follow_redirect!

      expect(response.body).to include("Campaign dispatch started.")
      expect(response.body).to include("Sending in progress")
    end

    it "responds with turbo streams so the show page stays subscribed" do
      campaign = create(:campaign)
      create(:campaign_recipient, campaign:)

      post dispatch_campaign_path(campaign), headers: { "ACCEPT" => Mime[:turbo_stream].to_s }

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include(%(target="flash_messages"))
      expect(response.body).to include(%(target="#{ActionView::RecordIdentifier.dom_id(campaign, :progress)}"))
      expect(response.body).to include("Campaign dispatch started.")
      expect(campaign.reload).to be_processing
    end

    it "does not enqueue a campaign that has already started" do
      campaign = create(:campaign, status: :processing)
      create(:campaign_recipient, campaign:)

      expect do
        post dispatch_campaign_path(campaign)
      end.not_to have_enqueued_job(DispatchCampaignJob)

      expect(response).to redirect_to(campaign_path(campaign))
      expect(campaign.reload).to be_processing

      follow_redirect!

      expect(response.body).to include("Campaign has already been sent or is currently sending.")
    end

    it "returns an unprocessable turbo stream response when already started" do
      campaign = create(:campaign, status: :processing)
      create(:campaign_recipient, campaign:)

      post dispatch_campaign_path(campaign), headers: { "ACCEPT" => Mime[:turbo_stream].to_s }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include("Campaign has already been sent or is currently sending.")
    end
  end
end
