class GroqService
    def self.extract_text_and_coordinates(file_path, fields)
      require 'groq'
      require 'base64'
      
      # APIキーを環境変数から取得
      api_key = ENV.fetch('GROQ_API_KEY')
      
      # Groqクライアントの初期化
      client = Groq::Client.new(api_key: api_key)
      
      # ファイルを読み込みBase64エンコード
      file_content = File.binread(file_path)
      base64_content = Base64.strict_encode64(file_content)
      mime_type = determine_mime_type(file_path)
      
      # 使用するモデルを指定
      model = ENV.fetch('GROQ_VISION_MODEL', 'llama3-70b-8192')
      
      # プロンプトを準備
      prompt = "この不動産契約書から以下の項目を抽出し、それぞれの抽出情報の正確な座標（x, y, width, height）も提供してください。座標はPDF内の実際の位置を示す必要があります。\n\n抽出項目: #{fields.join(', ')}\n\n各項目について以下の形式で回答してください：\n\n項目名: 抽出した値\n項目名 座標: {x: X座標, y: Y座標, width: 幅, height: 高さ}"
      
      # Groq APIリクエストの作成
      begin
        # Groq gemでのAPI呼び出し
        # 注意: 現在のGroq APIはマルチモーダル（画像）に対応していない可能性があるため、
        # 代替として最初にOCRサービスなどで画像/PDFからテキストを抽出する必要があるかもしれません
        
        # まず、別のOCRサービスで画像/PDFからテキストを抽出
        extracted_text = extract_text_with_ocr(file_path)
        
        # テキストを使ってGroq APIに問い合わせ
        response = client.chat(
          parameters: {
            messages: [
              {
                role: "system",
                content: "あなたは不動産契約書を分析するエキスパートです。契約書から重要な項目とその位置座標を抽出してください。"
              },
              {
                role: "user",
                content: "以下は不動産契約書から抽出したテキストです。このテキストから指定された項目を抽出し、それぞれの項目について推定される座標も提供してください。\n\n#{extracted_text}\n\n#{prompt}"
              }
            ],
            model: model,
            temperature: 0.2,
            max_tokens: 4000
          }
        )
        
        # レスポンスをパース
        if response && response.choices && response.choices.first
          content = response.choices.first.message.content
          parsed_items = parse_groq_response(content, fields)
          
          { items: parsed_items }
        else
          { items: [], error: "Groqからのレスポンスが無効です" }
        end
      rescue => e
        { items: [], error: "Groq API呼び出し中のエラー: #{e.message}" }
      end
    end
    
    def self.assess_lease_compliance(contract_items, assessment_criteria)
      require 'groq'
      
      # APIキーを環境変数から取得
      api_key = ENV.fetch('GROQ_API_KEY')
      
      # Groqクライアントの初期化
      client = Groq::Client.new(api_key: api_key)
      
      # 使用するモデルを指定
      model = ENV.fetch('GROQ_TEXT_MODEL', 'llama3-70b-8192')
      
      # プロンプトを準備
      system_prompt = "あなたは新会計法に基づいてリース契約を評価する専門家です。与えられた条件に基づいて契約の適合性を分析し、具体的な評価結果を提供してください。"
      
      user_prompt = "次の評価基準に基づいて、この不動産契約が新会計法のリース規定に準拠しているかどうかを評価してください:\n\n#{assessment_criteria}\n\n契約の詳細:\n#{JSON.pretty_generate(contract_items)}\n\n以下を提供してください：\n1) 適合率(%): 取得できた項目数と適合している項目数を元に定量的な適合率の値を計算\n2) 判定: 'compliant'または'non-compliant'で明示\n3) 判定理由: 詳細な分析と理由\n4) 改善のための提案や不足項目についての提案"
      
      # Groq APIリクエストの作成
      begin
        response = client.chat(
          parameters: {
            messages: [
              {
                role: "system",
                content: system_prompt
              },
              {
                role: "user",
                content: user_prompt
              }
            ],
            model: model,
            temperature: 0.2,
            max_tokens: 2000
          }
        )
        
        # レスポンスをパース
        if response && response.choices && response.choices.first
          content = response.choices.first.message.content
          parse_assessment_response(content)
        else
          {
            compliance_rate: 0,
            assessment: "Error",
            reasons: "Groqからレスポンスを取得できませんでした",
            recommendations: ""
          }
        end
      rescue => e
        {
          compliance_rate: 0,
          assessment: "Error",
          reasons: "Groq API呼び出し中のエラー: #{e.message}",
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
    
    def self.extract_text_with_ocr(file_path)
      # ここでOCRサービスを使用してテキスト抽出
      # 例: Google Cloud Vision、Amazon Textract、またはローカルのTesseractなど
      # 実装例として、シンプルなPDF抽出のためにpdf-readerを使用
      require 'pdf-reader'
      
      if File.extname(file_path).downcase == '.pdf'
        text = ""
        PDF::Reader.open(file_path) do |reader|
          reader.pages.each do |page|
            text += page.text + "\n\n"
          end
        end
        text
      else
        # 画像ファイルの場合は別のOCRサービスが必要
        # ここではダミーテキストを返す（実際の実装では適切なOCRサービスを使用）
        "この画像からはOCRでテキストを抽出する必要があります。適切なOCRサービスを実装してください。"
      end
    end
    
    def self.parse_groq_response(content, fields)
      # Groqレスポンスから構造化データと座標を抽出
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