class CampaignsController < ApplicationController
  def index
    @campaign = Campaign.new
    load_campaigns
  end

  def create
    creator = Campaigns::Create.new(campaign_params)

    if creator.call
      redirect_to campaign_path(creator.campaign), notice: "Campaign created successfully."
    else
      @campaign = creator.campaign
      load_campaigns
      render :index, status: :unprocessable_entity
    end
  end

  def show
    @campaign = Campaign.includes(campaign_recipients: :contact).find(params[:id])
    @campaign_recipients = @campaign.campaign_recipients.order(:id)
  end

  private

  def campaign_params
    params.require(:campaign).permit(:title, :recipient_list)
  end

  def load_campaigns
    @campaigns = Campaign.order(created_at: :desc)
  end
end
