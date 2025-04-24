# モデル生成
bundle exec bin/rails g model Contract title:string status:string
bundle exec bin/rails g model ContractItem contract:references name:string value:text x_coordinate:float y_coordinate:float width:float height:float
bundle exec bin/rails g model LeaseAssessment contract:references compliance_rate:float assessment:string reasons:text recommendations:text

# Active Storage設定（PDFやイメージの保存用）
bundle exec bin/rails active_storage:install

# コントローラー生成
bundle exec bin/rails g controller Contracts index show new create edit update destroy
bundle exec bin/rails g controller ContractItems update
bundle exec bin/rails g controller LeaseAssessments show update
bundle exec bin/rails g controller Api::Llm extract_text assess_lease