class OllamaService
    def self.extract_text_and_coordinates(file_path, fields)
      require 'ollama'
      require 'base64'
      
      # Ollamaクライアントの設定
      Ollama.base_url = ENV.fetch('OLLAMA_HOST', 'http://localhost:11434')
      
      # ファイルを読み込みBase64エンコード
      file_content = File.binread(file_path)
      base64_content = Base64.strict_encode64(file_content)
      mime_type = determine_mime_type(file_path)
      
      # プロンプトを準備
      system_prompt = "あなたは不動産契約書を分析するエキスパートです。契約書から重要な項目とその位置座標を抽出してください。"
      
      user_prompt = "この不動産契約書から以下の項目を抽出し、それぞれの抽出情報の正確な座標（x, y, width, height）も提供してください。座標はPDF内の実際の位置を示す必要があります。\n\n抽出項目: #{fields.join(', ')}\n\n各項目について以下の形式で回答してください：\n\n項目名: 抽出した値\n項目名 座標: {x: X座標, y: Y座標, width: 幅, height: 高さ}"
      
      # 使用するモデルを指定（マルチモーダル対応のモデルが必要）
      model = ENV.fetch('OLLAMA_VISION_MODEL', 'llava:13b')
      
      # Ollamaリクエストの作成
      begin
        response = Ollama::Client.generate(
          model: model,
          prompt: user_prompt,
          system: system_prompt,
          images: [base64_content],
          options: {
            temperature: 0.2,
            num_predict: 4000
          }
        )
        
        # レスポンスをパース
        if response && response["response"]
          content = response["response"]
          parsed_items = parse_ollama_response(content, fields)
          
          { items: parsed_items }
        else
          { items: [], error: "Ollamaからのレスポンスが無効です" }
        end
      rescue => e
        { items: [], error: "Ollama API呼び出し中のエラー: #{e.message}" }
      end
    end
    
    def self.assess_lease_compliance(contract_items, assessment_criteria)
      require 'ollama'
      
      # Ollamaクライアントの設定
      Ollama.base_url = ENV.fetch('OLLAMA_HOST', 'http://localhost:11434')
      
      # 使用するモデルを指定
      model = ENV.fetch('OLLAMA_TEXT_MODEL', 'llama3:8b')
      
      # プロンプトを準備
      system_prompt = "あなたは新会計法に基づいてリース契約を評価する専門家です。与えられた条件に基づいて契約の適合性を分析し、具体的な評価結果を提供してください。"
      
      user_prompt = "次の評価基準に基づいて、この不動産契約が新会計法のリース規定に準拠しているかどうかを評価してください:\n\n#{assessment_criteria}\n\n契約の詳細:\n#{JSON.pretty_generate(contract_items)}\n\n以下を提供してください：\n1) 適合率(%): 取得できた項目数と適合している項目数を元に定量的な適合率の値を計算\n2) 判定: 'compliant'または'non-compliant'で明示\n3) 判定理由: 詳細な分析と理由\n4) 改善のための提案や不足項目についての提案"
      
      # Ollamaリクエストの作成
      begin
        response = Ollama::Client.generate(
          model: model,
          prompt: user_prompt,
          system: system_prompt,
          options: {
            temperature: 0.2,
            num_predict: 2000
          }
        )
        
        # レスポンスをパース
        if response && response["response"]
          content = response["response"]
          parse_assessment_response(content)
        else
          {
            compliance_rate: 0,
            assessment: "Error",
            reasons: "Ollamaからレスポンスを取得できませんでした",
            recommendations: ""
          }
        end
      rescue => e
        {
          compliance_rate: 0,
          assessment: "Error",
          reasons: "Ollama API呼び出し中のエラー: #{e.message}",
          recommendations: ""
        }
      end
    end
    
    private
    
    def self.determine_mime_type(file_path)
      extension = File.extname(file_path).downcase
      case extension
      when '.pdf'
        'application/pdf'
      when '.jpg', '.jpeg'
        'image/jpeg'
      when '.png'
        'image/png'
      else
        'application/octet-stream' # デフォルトのMIMEタイプ
      end
    end
    
    def self.parse_ollama_response(content, fields)
      # Ollamaレスポンスから構造化データと座標を抽出
      items = []
      
      # 各フィールドの抽出
      fields.each do |field|
        if content.include?(field)
          # 値と座標を抽出
          value_match = content.match(/#{field}:\s*([^\n]+)/)
          coord_match = content.match(/#{field}\s*座標:\s*\{x:\s*([\d.]+),\s*y:\s*([\d.]+),\s*width:\s*([\d.]+),\s*height:\s*([\d.]+)\}/)
          
          if value_match && coord_match
            items << {
              name: field,
              value: value_match[1].strip,
              x_coordinate: coord_match[1].to_f,
              y_coordinate: coord_match[2].to_f,
              width: coord_match[3].to_f,
              height: coord_match[4].to_f
            }
          end
        end
      end
      
      items
    end
    
    def self.parse_assessment_response(content)
      # 評価レスポンスをパース
      compliance_rate_match = content.match(/適合率:?\s*([\d.]+)%/i)
      assessment_match = content.match(/判定:?\s*(compliant|non-compliant)/i)
      reasons_match = content.match(/判定理由:?\s*(.+?)(?=改善|提案|$)/im)
      recommendations_match = content.match(/(?:改善|提案):?\s*(.+)$/im)
      
      {
        compliance_rate: compliance_rate_match ? compliance_rate_match[1].to_f : 0,
        assessment: assessment_match ? assessment_match[1] : "Unknown",
        reasons: reasons_match ? reasons_match[1].strip : "",
        recommendations: recommendations_match ? recommendations_match[1].strip : ""
      }
    end
  end