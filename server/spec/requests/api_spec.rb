require 'spec_helper'
require 'json'

RSpec.describe 'GET /api/sun' do
  it 'returns data for a valid city and range' do
    # Stub Nominatim
    stub_request(:get, %r{https://nominatim\.openstreetmap\.org/search})
      .to_return(status: 200, body: [
        { lat: '38.7223', lon: '-9.1393' }
      ].to_json, headers: { 'Content-Type' => 'application/json' })

    # Stub Sunrise-Sunset for two days
    %w[2025-08-10 2025-08-11].each do |date|
      stub_request(:get, "https://api.sunrise-sunset.org/json")
        .with(query: hash_including({ "date" => date }))
        .to_return(status: 200, body: {
          results: {
            sunrise: "#{date}T06:45:10+01:00",
            sunset:  "#{date}T20:34:08+01:00",
            day_length: 49780
          },
          status: "OK"
        }.to_json, headers: { 'Content-Type' => 'application/json' })
    end

    get '/api/sun', { location: 'Lisbon', start: '2025-08-10', end: '2025-08-11' }
    expect(last_response.status).to eq 200
    body = JSON.parse(last_response.body)
    expect(body['location']['name']).to eq 'Lisbon'
    expect(body['days'].size).to eq 2
    expect(body['days'][0]['sunrise']).to include('06:45')
  end

  it 'handles invalid date' do
    get '/api/sun', { location: 'Lisbon', start: 'abc', end: '2025-08-11' }
    expect(last_response.status).to eq 400
  end
end
