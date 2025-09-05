require 'faraday'
require 'json'

class GeocodingService
  NOMINATIM_BASE = 'https://nominatim.openstreetmap.org/search'

  def initialize
    @conn = Faraday.new do |f|
      f.request :retry, max: 2, interval: 0.4, interval_randomness: 0.3, backoff_factor: 2
      f.response :raise_error
      f.adapter Faraday.default_adapter
    end
  end

  # Returns {lat:, lng:} or nil
  def lookup(query)
    params = {
      q: query,
      format: 'jsonv2',
      addressdetails: 0,
      limit: 1,
      featureType: 'city' # bias toward cities
    }
    # Include email per usage policy if available
    email = ENV['NOMINATIM_EMAIL']
    params[:email] = email if email && !email.empty?

    resp = @conn.get(NOMINATIM_BASE, params) do |req|
      req.headers['User-Agent'] = "SunriseSunsetApp/1.0 (+https://example.com)"
    end
    arr = JSON.parse(resp.body) rescue []
    return nil if arr.empty?
    { lat: arr[0]['lat'].to_f, lng: arr[0]['lon'].to_f }
  rescue Faraday::Error
    nil
  end
end
