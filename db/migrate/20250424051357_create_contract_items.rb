class CreateContractItems < ActiveRecord::Migration[8.0]
  def change
    create_table :contract_items do |t|
      t.references :contract, null: false, foreign_key: true
      t.string :name
      t.text :value
      t.float :x_coordinate
      t.float :y_coordinate
      t.float :width
      t.float :height

      t.timestamps
    end
  end
end
