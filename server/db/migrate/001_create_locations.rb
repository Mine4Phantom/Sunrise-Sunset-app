class CreateLocations < ActiveRecord::Migration[7.1]
  def change
    create_table :locations do |t|
      t.string :name, null: false
      t.float :lat, null: false
      t.float :lng, null: false
      t.string :tzid, null: false, default: 'UTC'
      t.timestamps
    end
    add_index :locations, "LOWER(name)"
  end
end
