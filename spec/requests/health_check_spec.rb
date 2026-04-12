require "rails_helper"

RSpec.describe "Health checks", type: :request do
  it "returns ok for the app health endpoint" do
    get "/up"

    expect(response).to have_http_status(:ok)
  end
end
