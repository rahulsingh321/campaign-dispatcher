require "rails_helper"

RSpec.describe Contact, type: :model do
  describe "validations" do
    it "requires a name" do
      contact = build(:contact, name: nil)

      expect(contact).not_to be_valid
      expect(contact.errors[:name]).to include("can't be blank")
    end

    it "requires a valid email" do
      contact = build(:contact, email: "not-an-email")

      expect(contact).not_to be_valid
      expect(contact.errors[:email]).to include("is invalid")
    end

    it "normalizes email before validation" do
      contact = create(:contact, email: "  PERSON@Example.COM ")

      expect(contact.email).to eq("person@example.com")
    end

    it "enforces case-insensitive email uniqueness" do
      create(:contact, email: "person@example.com")
      duplicate = build(:contact, email: "PERSON@EXAMPLE.COM")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:email]).to include("has already been taken")
    end
  end
end
