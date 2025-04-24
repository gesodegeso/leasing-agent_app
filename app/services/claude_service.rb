class ClaudeService
    def self.extract_text_and_coordinates(file_path, fields)
      require 'anthropic'
      require 'base64'
      
      # Anthropic クライアント設定
      client = Anthropic::Client.new(
        api_key: ENV['ANTHROPIC_API_KEY']
      )
      
      # ファイルを読み込みエンコード
      file_content = File.binread(file_path)
      base64_content = Base64.strict_encode64(file_content)
      
      # プロンプトを準備
      prompt = "この不動産契約書から以下の項目を抽出し、それぞれの抽出情報の正確な座標（x, y, width, height）も提供してください。抽出項目: #{fields.join(', ')}"
      
      # Anthropic APIを呼び出し
      response = client.messages(
        model: "claude-3-opus-20240229",
        max_tokens: 4000,
        messages: [
          {
            role: "user",
            content: [
              {
                type: "text",
                text: prompt
              },
              {
                type: "image",
                source: {
                  type: "base64",
                  media_type: File.extname(file_path) == '.pdf' ? "application/pdf" : "image/#{File.extname(file_path).sub('.', '')}",
                  data: base64_content
                }
              }
            ]
          }
        ]
      )
      
      # レスポンスをパース
      content = response.content.first.text
      parsed_items = parse_claude_response(content, fields)
      
      { items: parsed_items }
    end
    
    def self.assess_lease_compliance(contract_items, assessment_criteria)
      require 'anthropic'
      
      # Anthropic クライアント設定
      client = Anthropic::Client.new(
        api_key: ENV['ANTHROPIC_API_KEY']
      )
      
      # プロンプトを準備
      prompt = "次の評価基準に基づいて、この不動産契約が新会計法のリース規定に準拠しているかどうかを評価してください: #{assessment_criteria}。契約の詳細: #{contract_items.to_json}。以下を提供してください: 1) 適合率(%)、2) 判定(compliantかnon-compliant)、3) 判定理由、4) 改善のための提案や不足項目についての提案。"
      
      # Anthropic APIを呼び出し
      response = client.messages(
        model: "claude-3-opus-20240229",
        max_tokens: 2000,
        messages: [
          {
            role: "user",
            content: prompt
          }
        ]
      )
      
      # レスポンスをパース
      content = response.content.first.text
      parse_assessment_response(content)
    end
    
    private
    
    def self.parse_claude_response(content, fields)
      # Claudeレスポンスから構造化データと座標を抽出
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