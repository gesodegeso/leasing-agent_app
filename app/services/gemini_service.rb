class GeminiService
    def self.extract_text_and_coordinates(file_path, fields)
      require 'gemini'
      require 'base64'
      
      # APIキーを環境変数から取得
      api_key = ENV['GEMINI_API_KEY']
      
      # Geminiクライアントの初期化
      client = Gemini::Client.new(api_key: api_key)
      
      # ファイルを読み込みエンコード
      file_content = File.binread(file_path)
      base64_content = Base64.strict_encode64(file_content)
      file_mime_type = determine_mime_type(file_path)
      
      # プロンプトを準備
      prompt = "この不動産契約書から以下の項目を抽出し、それぞれの抽出情報の正確な座標（x, y, width, height）も提供してください。抽出項目: #{fields.join(', ')}"
      
      # リクエストの構築
      parts = [
        {
          text: prompt
        },
        {
          inline_data: {
            mime_type: file_mime_type,
            data: base64_content
          }
        }
      ]
      
      # Gemini APIを呼び出し
      begin
        response = client.generate_content(
          model: "gemini-pro-vision",
          contents: [{ parts: parts }],
          generation_config: {
            max_output_tokens: 4000,
            temperature: 0.2
          }
        )
        
        # レスポンスをパース
        if response.candidates && !response.candidates.empty?
          content = response.candidates[0].content.parts[0].text
          parsed_items = parse_gemini_response(content, fields)
          
          { items: parsed_items }
        else
          { items: [], error: "Gemini APIからのレスポンスが空でした" }
        end
      rescue => e
        { items: [], error: "Gemini API呼び出し中のエラー: #{e.message}" }
      end
    end
    
    def self.assess_lease_compliance(contract_items, assessment_criteria)
      require 'gemini'
      
      # APIキーを環境変数から取得
      api_key = ENV['GEMINI_API_KEY']
      
      # Geminiクライアントの初期化
      client = Gemini::Client.new(api_key: api_key)
      
      # プロンプトを準備
      prompt = "次の評価基準に基づいて、この不動産契約が新会計法のリース規定に準拠しているかどうかを評価してください: #{assessment_criteria}。契約の詳細: #{contract_items.to_json}。以下を提供してください: 1) 適合率(%)、2) 判定(compliantかnon-compliant)、3) 判定理由、4) 改善のための提案や不足項目についての提案。"
      
      # Gemini APIを呼び出し
      begin
        response = client.generate_content(
          model: "gemini-pro",
          contents: [{ parts: [{ text: prompt }] }],
          generation_config: {
            max_output_tokens: 2000,
            temperature: 0.2
          }
        )
        
        # レスポンスをパース
        if response.candidates && !response.candidates.empty?
          content = response.candidates[0].content.parts[0].text
          parse_assessment_response(content)
        else
          {
            compliance_rate: 0,
            assessment: "Error",
            reasons: "Gemini APIからレスポンスを取得できませんでした",
            recommendations: ""
          }
        end
      rescue => e
        {
          compliance_rate: 0,
          assessment: "Error",
          reasons: "Gemini API呼び出し中のエラー: #{e.message}",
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
    
    def self.parse_gemini_response(content, fields)
      # Geminiレスポンスから構造化データと座標を抽出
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