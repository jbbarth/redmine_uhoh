class Failure < ApplicationRecord
  include Redmine::SafeAttributes

  belongs_to :acknowledged_user, :class_name => "User", :foreign_key => "acknowledged_user_id"

  before_save :compute_signature

  safe_attributes :name, :message, :acknowledged, :backtrace, :acknowledged_user_id,
                  :path, :http_method, :login, :user_id, :context

  scope :not_acknowledged, lambda{ where(:acknowledged => false) }

  def short_message
    "#{message}".split("\n").first&.sub(Rails.root.to_s, "").to_s
  end

  def long_message
    "#{message}\n#{backtrace}".gsub(Rails.root.to_s, "")
  end

  def url
    "#{path}"
  end

  def compute_signature
    msg = short_message.gsub(/<([A-Z]\w+):0x\w+>/){ "<#{$1}:xxx>" }
                       .gsub(/(\bid\b['"`]?\s*=\s*)\d+/, '\1xxx')
    self.signature = "#{name}|#{msg}"
  end

  def acknowledge!
    self.safe_attributes = {:acknowledged => true,
                            :acknowledged_user_id => User.current.id}
    self.save
  end

  def acknowledge_similar_failures
    Failure.not_acknowledged.where(signature: self.signature).update_all(:acknowledged => true,
                                                                         :acknowledged_user_id => User.current.id)
  end

  def acknowledge_all_failures
    Failure.not_acknowledged.update_all(:acknowledged => true, :acknowledged_user_id => User.current.id)
  end
end
