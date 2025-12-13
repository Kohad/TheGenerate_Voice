class CreateVoiceGenerations < ActiveRecord::Migration[8.0]
  def change
    create_table :voice_generations do |t|
      t.text :text, null: false
      t.string :voice_id
      t.string :status, default: "queued"
      t.string :provider
      t.text :error

      t.timestamps
    end
  end
end
