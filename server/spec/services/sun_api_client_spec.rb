require 'spec_helper'
require_relative '../../services/sun_api_client'

RSpec.describe SunApiClient do
  it 'parses OK responses' do
    stub_request(:get, "https://api.sunrise-sunset.org/json")
      .with(query: hash_including({ "date" => "2025-08-10" }))
      .to_return(status: 200, body: {
        results: {
          sunrise: "2025-08-10T06:45:10+01:00",
          sunset:  "2025-08-10T20:34:08+01:00",
          day_length: 49780
        },
        status: "OK"
      }.to_json, headers: { 'Content-Type' => 'application/json' })

    client = SunApiClient.new
    res = client.fetch(lat: 38.7, lng: -9.1, date: Date.parse("2025-08-10"), tzid: "Europe/Lisbon")
    expect(res[:status]).to eq 'OK'
    expect(res[:results][:sunrise]).to include("2025-08-10T06:45:10")
  end
end
