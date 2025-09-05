# frozen_string_literal: true
require 'sinatra/base'
require 'sinatra/activerecord'
require 'json'
require 'faraday'
require 'faraday/retry'
require 'tzinfo'
require 'timezone_finder'
require 'date'
require 'time'

require_relative './models/location'
require_relative './models/sun_event'
require_relative './services/geocoding_service'
require_relative './services/sun_api_client'

class SunriseApp < Sinatra::Base
  not_found do
    status 404
    {
      error: 'Not Found',
      message: 'The resource you are looking for does not exist. Please check the URL or API endpoint.'
    }.to_json
  end

  error 400 do
    status 400
    {
      error: 'Bad Request',
      message: env['sinatra.error']&.message || 'The request could not be understood or was missing required parameters.'
    }.to_json
  end

  register Sinatra::ActiveRecordExtension
  set :database_file, 'config/database.yml'

  configure do
    set :bind, ENV.fetch('BIND', '0.0.0.0')
    set :port, ENV.fetch('PORT', 4567).to_i
    enable :logging
  end

  before do
    headers 'Content-Type' => 'application/json'
  end

  # Basic CORS
  before do
    response.headers['Access-Control-Allow-Origin'] = '*'
    response.headers['Access-Control-Allow-Methods'] = 'GET,OPTIONS'
    response.headers['Access-Control-Allow-Headers'] = 'Content-Type,Authorization'
  end

  options '/api/*' do
    200
  end

  get '/health' do
    { status: 'ok', time: Time.now.utc.iso8601 }.to_json
  end

  # Example: /api/sun?location=Lisbon&start=2025-08-10&end=2025-08-12
  get '/api/sun' do
    begin
      location_name = params['location']&.strip
      start_str = params['start']
      end_str   = params['end']

      halt 400, { error: 'Missing parameters: location, start, end' }.to_json unless location_name && start_str && end_str

      start_date = Date.iso8601(start_str) rescue halt(400, { error: 'Invalid start date (use YYYY-MM-DD)' }.to_json)
      end_date   = Date.iso8601(end_str)   rescue halt(400, { error: 'Invalid end date (use YYYY-MM-DD)' }.to_json)

      halt 400, { error: 'start must be on or before end' }.to_json if start_date > end_date
      days = (end_date - start_date).to_i + 1
      halt 400, { error: 'Range too large (max 31 days)' }.to_json if days > 31

      # Geocode & tzid
      location = Location.find_by('lower(name) = ?', location_name.downcase)
      if location.nil?
        gc = GeocodingService.new
        geo = gc.lookup(location_name)
        halt 404, { error: 'Location not found' }.to_json if geo.nil?

        tf = TimezoneFinder.create
        tzid = tf.timezone_at(lat: geo[:lat], lng: geo[:lng]) || 'UTC'

        location = Location.create!(name: location_name, lat: geo[:lat], lng: geo[:lng], tzid: tzid)
      end

      client = SunApiClient.new

      results = []
      (start_date..end_date).each do |date|
        record = SunEvent.find_by(location_id: location.id, date: date)
        unless record
          api = client.fetch(lat: location.lat, lng: location.lng, date: date, tzid: location.tzid)
          if api[:status] != 'OK'
            # Cache negative lookups minimally
            record = SunEvent.create!(
              location_id: location.id, date: date,
              sunrise: nil, sunset: nil, day_length: nil,
              golden_hour_morning_start: nil, golden_hour_morning_end: nil,
              golden_hour_evening_start: nil, golden_hour_evening_end: nil,
              raw_json: api.to_json
            )
          else
            sunrise = api[:results][:sunrise] ? Time.parse(api[:results][:sunrise]) : nil
            sunset  = api[:results][:sunset]  ? Time.parse(api[:results][:sunset])  : nil
            day_len = api[:results][:day_length]

            gh_m_start = sunrise
            gh_m_end   = sunrise ? (sunrise + 3600) : nil
            gh_e_end   = sunset
            gh_e_start = sunset  ? (sunset - 3600) : nil

            record = SunEvent.create!(
              location_id: location.id, date: date,
              sunrise: sunrise, sunset: sunset, day_length: day_len,
              golden_hour_morning_start: gh_m_start, golden_hour_morning_end: gh_m_end,
              golden_hour_evening_start: gh_e_start, golden_hour_evening_end: gh_e_end,
              raw_json: api.to_json
            )
          end
        end

        results << {
          date: date.to_s,
          sunrise: record.sunrise&.iso8601,
          sunset: record.sunset&.iso8601,
          day_length: record.day_length,
          golden_hour_morning_start: record.golden_hour_morning_start&.iso8601,
          golden_hour_morning_end: record.golden_hour_morning_end&.iso8601,
          golden_hour_evening_start: record.golden_hour_evening_start&.iso8601,
          golden_hour_evening_end: record.golden_hour_evening_end&.iso8601
        }
      end

      payload = {
        location: { name: location.name, lat: location.lat, lng: location.lng, tzid: location.tzid },
        range: { start: start_date.to_s, end: end_date.to_s },
        days: results
      }

      payload.to_json
    rescue => e
      status 500
      { error: 'Internal server error', detail: e.message }.to_json
    end
  end
end
