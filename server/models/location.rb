class Location < ActiveRecord::Base
  has_many :sun_events
  validates :name, presence: true
end
