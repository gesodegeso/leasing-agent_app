class ProcessContractJob < ApplicationJob
    queue_as :default
  
    def perform(contract_id)
      # テキストと座標を抽出
      LlmService.extract_text_from_contract(contract_id)
      
      # リース適合性を評価
      LlmService.assess_lease_compliance(contract_id)
    end
  end
  
  # app/jobs/reassess_lease_job.rb
  class ReassessLeaseJob < ApplicationJob
    queue_as :default
  
    def perform(contract_id)
      LlmService.assess_lease_compliance(contract_id)
    end
  end