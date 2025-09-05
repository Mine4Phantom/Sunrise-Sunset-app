require 'faraday'
require 'json'

class SunApiClient
  BASE = 'https://api.sunrise-sunset.org/json'

  def initialize
    @conn = Faraday.new do |f|
      f.request :retry, max: 2, interval: 0.4, interval_randomness: 0.3, backoff_factor: 2
      f.response :raise_error
      f.adapter Faraday.default_adapter
    end
  end

  def fetch(lat:, lng:, date:, tzid: 'UTC')
    params = {
      lat: lat,
      lng: lng,
      date: date.to_s,
      formatted: 0,
      tzid: tzid
    }
    resp = @conn.get(BASE, params)
    body = JSON.parse(resp.body) rescue {}
    # Normalize
    res = body['results'] || {}
    {
      status: body['status'] || 'UNKNOWN',
      results: {
        sunrise: res['sunrise'],
        sunset: res['sunset'],
        day_length: res['day_length'],
        civil_twilight_begin: res['civil_twilight_begin'],
        civil_twilight_end: res['civil_twilight_end']
      }
    }
  rescue Faraday::Error => e
    { status: 'NETWORK_ERROR', error: e.message, results: {} }
  end
end
