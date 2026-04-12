class CreateCampaigns < ActiveRecord::Migration[7.2]
  def change
    create_table :campaigns do |t|
      t.string :title, null: false
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_check_constraint :campaigns, "status IN (0, 1, 2)", name: "campaigns_status_check"
  end
end
