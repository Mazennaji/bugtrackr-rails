class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV["GMAIL_USERNAME"].presence || "notifications@bugtrackr.local" }
  layout "mailer"
end
