# app/services/llm_service.rb
class LlmService
  def self.extract_text_from_contract(contract_id, provider = 'openai')
    contract = Contract.find(contract_id)
    
    # ファイルパスを取得
    file_path = ActiveStorage::Blob.service.path_for(contract.document.key)
    
    # プロバイダーに応じてテキストと座標を抽出
    case provider.to_s.downcase
    when 'openai'
      result = OpenaiService.extract_text_and_coordinates(file_path, Contract::FIELDS)
    when 'gemini'
      result = GeminiService.extract_text_and_coordinates(file_path, Contract::FIELDS)
    when 'claude'
      result = ClaudeService.extract_text_and_coordinates(file_path, Contract::FIELDS)
    when 'groq'
      # Groqはビジョン機能を直接サポートしていない可能性があるため、特殊な処理
      result = GroqService.extract_text_and_coordinates(file_path, Contract::FIELDS)
    when 'ollama'
      # Ollamaもローカルでの特殊な設定が必要
      result = OllamaService.extract_text_and_coordinates(file_path, Contract::FIELDS)
    else
      raise "対応していないLLMプロバイダー: #{provider}"
    end
    
    # 抽出した項目をデータベースに保存
    save_extracted_items(contract, result[:items])
    
    # エラーメッセージがあれば保存またはログに記録
    log_errors(contract, result[:error]) if result[:error].present?
    
    result
  end
  
  def self.assess_lease_compliance(contract_id, provider = 'openai')
    contract = Contract.find(contract_id)
    
    # Wordファイルから評価基準を読み込む
    assessment_criteria = read_assessment_criteria_from_word_file
    
    # 契約項目を取得
    contract_items = contract.contract_items.map { |item| { name: item.name, value: item.value } }
    
    # プロバイダーに応じてリース評価を実行
    case provider.to_s.downcase
    when 'openai'
      result = OpenaiService.assess_lease_compliance(contract_items, assessment_criteria)
    when 'gemini'
      result = GeminiService.assess_lease_compliance(contract_items, assessment_criteria)
    when 'claude'
      result = ClaudeService.assess_lease_compliance(contract_items, assessment_criteria)
    when 'groq'
      result = GroqService.assess_lease_compliance(contract_items, assessment_criteria)
    when 'ollama'
      result = OllamaService.assess_lease_compliance(contract_items, assessment_criteria)
    else
      raise "対応していないLLMプロバイダー: #{provider}"
    end
    
    # 評価結果をデータベースに保存
    save_assessment(contract, result)
    
    result
  end
  
  # 利用可能なLLMプロバイダーを返す
  def self.available_providers
    providers = ['openai']
    
    # 各プロバイダーの環境変数が設定されていれば利用可能とする
    providers << 'claude' if ENV['ANTHROPIC_API_KEY'].present?
    providers << 'gemini' if ENV['GEMINI_API_KEY'].present?
    providers << 'groq' if ENV['GROQ_API_KEY'].present?
    
    # Ollamaはホストが設定されているか、デフォルトの localhost:11434 に接続できれば利用可能
    if ENV['OLLAMA_HOST'].present?
      providers << 'ollama'
    else
      begin
        require 'net/http'
        uri = URI('http://localhost:11434/api/version')
        response = Net::HTTP.get_response(uri)
        providers << 'ollama' if response.is_a?(Net::HTTPSuccess)
      rescue => e
        # 接続エラーの場合は利用不可
        Rails.logger.warn "Ollamaサーバーに接続できません: #{e.message}"
      end
    end
    
    providers
  end
  
  private
  
  def self.save_extracted_items(contract, items)
    # 既存の項目を削除
    contract.contract_items.destroy_all
    
    # 新しい項目を保存
    items.each do |item|
      contract.contract_items.create!(
        name: item[:name],
        value: item[:value],
        x_coordinate: item[:x_coordinate],
        y_coordinate: item[:y_coordinate],
        width: item[:width],
        height: item[:height]
      )
    end
  end
  
  def self.save_assessment(contract, assessment)
    # 既存の評価があれば更新、なければ新規作成
    if contract.lease_assessment.present?
      contract.lease_assessment.update!(
        compliance_rate: assessment[:compliance_rate],
        assessment: assessment[:assessment],
        reasons: assessment[:reasons],
        recommendations: assessment[:recommendations]
      )
    else
      contract.create_lease_assessment!(
        compliance_rate: assessment[:compliance_rate],
        assessment: assessment[:assessment],
        reasons: assessment[:reasons],
        recommendations: assessment[:recommendations]
      )
    end
  end
  
  def self.read_assessment_criteria_from_word_file
    # Wordファイルから評価基準を読み込むロジック
    require 'docx'
    
    # Wordファイルのパスを指定
    file_path = Rails.root.join('config', 'lease_assessment_criteria.docx')
    
    # ファイルが存在しない場合はエラー
    unless File.exist?(file_path)
      Rails.logger.error "リース評価基準ファイルが見つかりません: #{file_path}"
      return "リース評価基準ファイルが見つかりません。適切な評価を行うには、config/lease_assessment_criteria.docxファイルを配置してください。"
    end
    
    # ファイルから内容を読み込み
    begin
      doc = Docx::Document.open(file_path)
      content = doc.paragraphs.map(&:text).join("\n")
      
      # 内容が空の場合はエラー
      if content.strip.empty?
        Rails.logger.error "リース評価基準ファイルの内容が空です"
        return "リース評価基準ファイルの内容が空です。適切な評価基準を記載してください。"
      end
      
      content
    rescue => e
      Rails.logger.error "Wordファイルの読み込みエラー: #{e.message}"
      return "リース評価基準ファイルの読み込み中にエラーが発生しました: #{e.message}"
    end
  end
  
  def self.log_errors(contract, error_message)
    # エラーをログに記録
    Rails.logger.error "契約ID #{contract.id} の処理中にエラー: #{error_message}"
    
    # 契約のステータスを更新するなどの処理を追加することも可能
    contract.update(status: "処理エラー: #{error_message.truncate(100)}") if contract.respond_to?(:status)
  end
end