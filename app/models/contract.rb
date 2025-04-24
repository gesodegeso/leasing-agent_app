# app/models/contract.rb
class Contract < ApplicationRecord
    has_many :contract_items, dependent: :destroy
    has_one :lease_assessment, dependent: :destroy
    has_one_attached :document
  
    validates :title, presence: true
    validates :document, presence: true, 
              content_type: ['application/pdf', 'image/png', 'image/jpeg']
              
    # 契約書から抽出する項目
    FIELDS = [
      'contract_number',
      'lessor',
      'lessee',
      'building_name',
      'building_address',
      'area_sqm',
      'contract_date',
      'lease_start_date',
      'lease_end_date',
      'rights_fee',
      'auto_renewal',
      'auto_renewal_deadline',
      'contract_period',
      'rent_before_tax',
      'rent_tax',
      'rent_total',
      'maintenance_fee_before_tax',
      'maintenance_fee_tax',
      'maintenance_fee_total',
      'renewal_fee',
      'security_deposit',
      'key_money',
      'total_contract_amount_before_tax',
      'payment_due_date',
      'free_rent',
      'free_rent_start_date',
      'free_rent_end_date',
      'vehicle_number',
      'construction_cooperation_money',
      'other_items'
    ]
  end
  
  # app/models/contract_item.rb
  class ContractItem < ApplicationRecord
    belongs_to :contract
    
    validates :name, presence: true
    validates :value, presence: true
    validates :x_coordinate, :y_coordinate, :width, :height, 
              presence: true, 
              numericality: true
  end
  
  # app/models/lease_assessment.rb
  class LeaseAssessment < ApplicationRecord
    belongs_to :contract
    
    validates :compliance_rate, presence: true, 
              numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
    validates :assessment, presence: true
    validates :reasons, presence: true
  end