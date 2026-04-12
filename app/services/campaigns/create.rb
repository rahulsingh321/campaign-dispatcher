require "set"

module Campaigns
  class Create
    attr_reader :campaign

    def initialize(attributes)
      @campaign = Campaign.new(
        title: attributes[:title],
        recipient_list: attributes[:recipient_list]
      )
    end

    def call
      recipient_attributes, recipient_errors = parse_recipient_list
      campaign.valid?
      recipient_errors.each { |message| add_recipient_list_error(message) }
      return false if campaign.errors.any?

      ActiveRecord::Base.transaction do
        campaign.save!

        recipient_attributes.each do |attributes|
          contact = find_or_create_contact!(attributes)
          campaign.campaign_recipients.create!(contact:)
        end
      end

      true
    end

    private

    def parse_recipient_list
      parsed_recipients = []
      errors = []
      seen_emails = Set.new
      recipient_line_present = false

      campaign.recipient_list.to_s.lines.each_with_index do |raw_line, index|
        line = raw_line.strip
        next if line.blank?

        recipient_line_present = true
        line_number = index + 1

        if line.count(",") != 1
          errors << "Line #{line_number} must use the format Name,email@example.com"
          next
        end

        name, email = line.split(",", 2).map(&:strip)

        if name.blank? || email.blank?
          errors << "Line #{line_number} must use the format Name,email@example.com"
          next
        end

        normalized_email = email.downcase

        unless normalized_email.match?(URI::MailTo::EMAIL_REGEXP)
          errors << "Line #{line_number} email is invalid"
          next
        end

        unless seen_emails.add?(normalized_email)
          errors << "Line #{line_number} duplicates #{normalized_email}"
          next
        end

        parsed_recipients << { name:, email: normalized_email }
      end

      unless recipient_line_present
        errors << "must include at least one recipient"
      end

      [ parsed_recipients, errors ]
    end

    def find_or_create_contact!(attributes)
      contact = Contact.find_or_initialize_by(email: attributes[:email])
      return contact unless contact.new_record?

      contact.name = attributes[:name]
      contact.save!
      contact
    end

    def add_recipient_list_error(message)
      campaign.errors.add(:recipient_list, message)
    end
  end
end
