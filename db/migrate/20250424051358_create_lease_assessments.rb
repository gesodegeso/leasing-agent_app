class CreateLeaseAssessments < ActiveRecord::Migration[8.0]
  def change
    create_table :lease_assessments do |t|
      t.references :contract, null: false, foreign_key: true
      t.float :compliance_rate
      t.string :assessment
      t.text :reasons
      t.text :recommendations

      t.timestamps
    end
  end
end
