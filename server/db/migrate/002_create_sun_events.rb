class CreateSunEvents < ActiveRecord::Migration[7.1]
  def change
    create_table :sun_events do |t|
      t.references :location, null: false, foreign_key: true
      t.date :date, null: false
      t.datetime :sunrise
      t.datetime :sunset
      t.integer :day_length
      t.datetime :golden_hour_morning_start
      t.datetime :golden_hour_morning_end
      t.datetime :golden_hour_evening_start
      t.datetime :golden_hour_evening_end
      t.text :raw_json
      t.timestamps
    end
    add_index :sun_events, [:location_id, :date], unique: true
  end
end
