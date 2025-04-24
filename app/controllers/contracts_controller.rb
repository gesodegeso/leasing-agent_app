class ContractsController < ApplicationController
  before_action :set_contract, only: [:show, :edit, :update, :destroy]

  def index
    @contracts = Contract.all.order(created_at: :desc)
  end

  def show
    # 契約と関連項目を表示
  end

  def new
    @contract = Contract.new
  end

  def create
    @contract = Contract.new(contract_params)

    if @contract.save
      # LLMで文書処理
      ProcessContractJob.perform_later(@contract.id)
      
      redirect_to @contract, notice: '契約書がアップロードされ、処理が開始されました。'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    # 契約書のメタデータ編集
  end

  def update
    if @contract.update(contract_params)
      redirect_to @contract, notice: '契約書情報が更新されました。'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @contract.destroy
    redirect_to contracts_path, notice: '契約書が削除されました。'
  end

  private

  def set_contract
    @contract = Contract.find(params[:id])
  end

  def contract_params
    params.require(:contract).permit(:title, :document)
  end
end

# app/controllers/contract_items_controller.rb
class ContractItemsController < ApplicationController
  before_action :set_contract_item, only: [:update]

  def update
    if @contract_item.update(contract_item_params)
      # 項目更新後にリース評価を再実行
      ReassessLeaseJob.perform_later(@contract_item.contract.id)
      
      respond_to do |format|
        format.json { render json: { success: true, item: @contract_item, reassessment_triggered: true } }
      end
    else
      respond_to do |format|
        format.json { render json: { success: false, errors: @contract_item.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  private

  def set_contract_item
    @contract_item = ContractItem.find(params[:id])
  end

  def contract_item_params
    params.require(:contract_item).permit(:value)
  end
end

# app/controllers/lease_assessments_controller.rb
class LeaseAssessmentsController < ApplicationController
  before_action :set_contract

  def show
    @lease_assessment = @contract.lease_assessment
  end

  def update
    @lease_assessment = @contract.lease_assessment

    if @lease_assessment.update(lease_assessment_params)
      respond_to do |format|
        format.json { render json: { success: true, assessment: @lease_assessment } }
      end
    else
      respond_to do |format|
        format.json { render json: { success: false, errors: @lease_assessment.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  private

  def set_contract
    @contract = Contract.find(params[:contract_id])
  end

  def lease_assessment_params
    params.require(:lease_assessment).permit(:assessment, :reasons, :recommendations)
  end
end

# app/controllers/api/llm_controller.rb
class Api::LlmController < ApplicationController
  protect_from_forgery with: :null_session
  
  def extract_text
    contract_id = params[:contract_id]
    llm_provider = params[:provider] || 'openai'

    result = LlmService.extract_text_from_contract(contract_id, llm_provider)

    render json: result
  end

  def assess_lease
    contract_id = params[:contract_id]
    llm_provider = params[:provider] || 'openai'

    result = LlmService.assess_lease_compliance(contract_id, llm_provider)

    render json: result
  end
end