class CampaignsController < ApplicationController
  before_action :set_campaign, only: [ :show, :start_dispatch ]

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
      render :index, status: :unprocessable_content
    end
  end

  def show
    @campaign_recipients = @campaign.campaign_recipients.order(:id)
  end

  def start_dispatch
    if Campaigns::StartDispatch.new(@campaign).call
      respond_to do |format|
        format.html do
          redirect_to campaign_path(@campaign), notice: "Campaign dispatch started."
        end
        format.turbo_stream do
          flash.now[:notice] = "Campaign dispatch started."
          render turbo_stream: [
            turbo_stream.replace("flash_messages", partial: "shared/flash"),
            turbo_stream.replace(
              helpers.dom_id(@campaign, :progress),
              partial: "campaigns/campaign_progress",
              locals: { campaign: @campaign.reload }
            )
          ]
        end
      end
    else
      respond_to do |format|
        format.html do
          redirect_to campaign_path(@campaign), alert: "Campaign has already been sent or is currently sending."
        end
        format.turbo_stream do
          flash.now[:alert] = "Campaign has already been sent or is currently sending."
          render turbo_stream: [
            turbo_stream.replace("flash_messages", partial: "shared/flash"),
            turbo_stream.replace(
              helpers.dom_id(@campaign, :progress),
              partial: "campaigns/campaign_progress",
              locals: { campaign: @campaign.reload }
            )
          ], status: :unprocessable_content
        end
      end
    end
  end

  private

  def set_campaign
    @campaign = Campaign.includes(campaign_recipients: :contact).find(params[:id])
  end

  def campaign_params
    params.require(:campaign).permit(:title, :recipient_list)
  end

  def load_campaigns
    @campaigns = Campaign.order(created_at: :desc)
  end
end
