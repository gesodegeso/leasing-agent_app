class LlmService
    def self.extract_text_from_contract(contract_id, provider = 'openai')
      contract = Contract.find(contract_id)
      
      # ファイルパスを取得
      file_path = ActiveStorage::Blob.service.path_for(contract.document.key)
      
      # プロバイダーに応じてテキストと座標を抽出
      case provider
      when 'openai'
        result = OpenaiService.extract_text_and_coordinates(file_path, Contract::FIELDS)
      when 'gemini'
        result = GeminiService.extract_text_and_coordinates(file_path, Contract::FIELDS)
      when 'claude'
        result = ClaudeService.extract_text_and_coordinates(file_path, Contract::FIELDS)
      when 'groq'
        result = GroqService.extract_text_and_coordinates(file_path, Contract::FIELDS)
      when 'ollama'
        result = OllamaService.extract_text_and_coordinates(file_path, Contract::FIELDS)
      else
        raise "対応していないLLMプロバイダー: #{provider}"
      end
      
      # 抽出した項目をデータベースに保存
      save_extracted_items(contract, result[:items])
      
      result
    end
    
    def self.assess_lease_compliance(contract_id, provider = 'openai')
      contract = Contract.find(contract_id)
      
      # Wordファイルから評価基準を読み込む
      assessment_criteria = read_assessment_criteria_from_word_file
      
      # 契約項目を取得
      contract_items = contract.contract_items.map { |item| { name: item.name, value: item.value } }
      
      # プロバイダーに応じてリース評価を実行
      case provider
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
    
    private
    
    def self.save_extracted_items(contract, items)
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
      # 実際のワードファイル読み込みロジックはここに実装
      require 'mammoth'
      
      # Wordファイルのパスを指定
      file_path = Rails.root.join('config', 'lease_assessment_criteria.docx')
      
      # Mammothを使用してWordファイルをテキストに変換
      result = Mammoth.convert_to_html(file_path)
      
      # HTMLからプレーンテキストを抽出
      result.value
    end
  end