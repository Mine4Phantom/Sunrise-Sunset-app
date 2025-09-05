import React, { useMemo, useState } from 'react'
import { LineChart, Line, XAxis, YAxis, Tooltip, ResponsiveContainer, CartesianGrid, Legend } from 'recharts'

type Day = {
  date: string
  sunrise: string | null
  sunset: string | null
  day_length: number | null
  golden_hour_morning_start: string | null
  golden_hour_morning_end: string | null
  golden_hour_evening_start: string | null
  golden_hour_evening_end: string | null
}

type ApiResponse = {
  location: { name: string, lat: number, lng: number, tzid: string }
  range: { start: string, end: string }
  days: Day[]
}

const API = import.meta.env.VITE_API_BASE_URL || 'http://localhost:4567'

function toMinutes(t: string | null): number | null {
  if (!t) return null
  const d = new Date(t)
  return d.getHours() * 60 + d.getMinutes()
}

function hhmm(t: string | null) {
  if (!t) return '—'
  const d = new Date(t); 
  const h = String(d.getHours()).padStart(2, '0')
  const m = String(d.getMinutes()).padStart(2, '0')
  return `${h}:${m}`
}

export default function App() {
  const [location, setLocation] = useState('Lisbon')
  const [start, setStart] = useState('2025-08-10')
  const [end, setEnd] = useState('2025-08-15')
  const [data, setData] = useState<ApiResponse | null>(null)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState<string | null>(null)

  async function fetchData() {
    setError(null)
    setLoading(true)
    try {
      const url = `${API}/api/sun?location=${encodeURIComponent(location)}&start=${start}&end=${end}`
      const res = await fetch(url)
      if (!res.ok) throw new Error(`${res.status} ${res.statusText}`)
      const json = await res.json() as ApiResponse
      setData(json)
    } catch (e: any) {
      setError(e.message || 'Request failed')
    } finally {
      setLoading(false)
    }
  }

  const chartData = useMemo(() => {
    if (!data) return []
    return data.days.map(d => ({
      date: d.date,
      sunriseMin: toMinutes(d.sunrise),
      sunsetMin: toMinutes(d.sunset),
      dayLength: d.day_length
    }))
  }, [data])

  return (
    <div className="container">
      <div className="card">
        <h1 className="title">Sunrise & Sunset</h1>
        <div className="row">
          <div>
            <label>Location<br />
              <input value={location} onChange={e => setLocation(e.target.value)} placeholder="Lisbon or London" />
            </label>
          </div>
          <div>
            <label>Start date<br />
              <input type="date" value={start} onChange={e => setStart(e.target.value)} />
            </label>
          </div>
          <div>
            <label>End date<br />
              <input type="date" value={end} onChange={e => setEnd(e.target.value)} />
            </label>
          </div>
          <div style={{flex: '0 0 auto'}}>
            <button onClick={fetchData} disabled={loading}>{loading ? 'Loading…' : 'Fetch'}</button>
          </div>
        </div>

        {error && <div className="error">Error: {error}</div>}

        {data && (
          <>
            <p style={{marginTop: 16}}>Showing <b>{data.location.name}</b> in <code>{data.location.tzid}</code> from <b>{data.range.start}</b> to <b>{data.range.end}</b></p>
            <div style={{height: 320}} className="card" >
              <ResponsiveContainer width="100%" height="100%">
                <LineChart data={chartData} margin={{ top: 20, right: 30, left: 10, bottom: 20 }}>
                  <CartesianGrid strokeDasharray="3 3" />
                  <XAxis dataKey="date" />
                  <YAxis domain={[0, 24*60]} tickFormatter={(v) => `${Math.floor(v/60)}:${String(v%60).padStart(2,'0')}`} />
                  <Tooltip formatter={(v:any, n:any) => {
                    if (n === 'dayLength') return [`${Math.floor(v/3600)}h ${Math.floor((v%3600)/60)}m`, 'Day Length']
                    const min = Number(v)
                    return [`${String(Math.floor(min/60)).padStart(2,'0')}:${String(Math.floor(min%60)).padStart(2,'0')}`, n === 'sunriseMin' ? 'Sunrise' : 'Sunset']
                  }} />
                  <Legend />
                  <Line type="monotone" dataKey="sunriseMin" name="Sunrise" dot={false} />
                  <Line type="monotone" dataKey="sunsetMin" name="Sunset" dot={false} />
                </LineChart>
              </ResponsiveContainer>
            </div>

            <div style={{marginTop: 20}} className="card">
              <table>
                <thead>
                  <tr>
                    <th>Date</th>
                    <th>Sunrise</th>
                    <th>Sunset</th>
                    <th>Golden Hour (AM)</th>
                    <th>Golden Hour (PM)</th>
                    <th>Day Length</th>
                  </tr>
                </thead>
                <tbody>
                  {data.days.map(d => (
                    <tr key={d.date}>
                      <td>{d.date}</td>
                      <td>{hhmm(d.sunrise)}</td>
                      <td>{hhmm(d.sunset)}</td>
                      <td>{`${hhmm(d.golden_hour_morning_start)}–${hhmm(d.golden_hour_morning_end)}`}</td>
                      <td>{`${hhmm(d.golden_hour_evening_start)}–${hhmm(d.golden_hour_evening_end)}`}</td>
                      <td>{d.day_length != null ? `${Math.floor(d.day_length/3600)}h ${Math.floor((d.day_length%3600)/60)}m` : '—'}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </>
        )}
        <div className="footer">
          Data by <a href="https://sunrise-sunset.org/api" target="_blank">Sunrise-Sunset.org</a> • Geocoding by <a href="https://nominatim.org/" target="_blank">Nominatim / OSM</a>
        </div>
      </div>
    </div>
  )
}
