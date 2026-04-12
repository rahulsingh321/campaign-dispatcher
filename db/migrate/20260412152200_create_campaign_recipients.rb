class CreateCampaignRecipients < ActiveRecord::Migration[7.2]
  def change
    create_table :campaign_recipients do |t|
      t.references :campaign, null: false, foreign_key: true
      t.references :contact, null: false, foreign_key: true
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :campaign_recipients, [ :campaign_id, :status ]
    add_index :campaign_recipients, [ :campaign_id, :contact_id ], unique: true
    add_check_constraint :campaign_recipients, "status IN (0, 1, 2)", name: "campaign_recipients_status_check"
  end
end
