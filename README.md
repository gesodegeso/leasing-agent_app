# 不動産契約書処理システム

このシステムは、不動産契約書のPDFや画像からテキストを抽出し、新会計法に基づくリース判定を行うRuby on Railsアプリケーションです。

## システム要件

* Ruby バージョン: 3.4.6
* Rails バージョン: 8.0.2
* データベース: SQLite 3
* その他の依存関係: 各種LLMプロバイダーのAPIキー (OpenAI, Claude, Gemini, Groq, Ollama)

## システム構成

このアプリケーションは以下の主な機能を提供します：

* 不動産契約書のPDFまたは画像のアップロード
* LLMを使用した契約書からのテキスト抽出と座標の記録
* 新会計法に基づくリース判定
* PDFビューアでのテキスト抽出箇所のハイライト表示
* 抽出データの編集と再判定機能
* Tailwind CSSを使用したモダンなUI

## セットアップ方法

### 1. リポジトリのクローン

```bash
git clone [repository-url]
cd real-estate-contract-processor
```

### 2. 依存関係のインストール

```bash
bundle install
```

### 3. 環境変数の設定

`.env`ファイルを作成し、以下の環境変数を設定します：

```
OPENAI_API_KEY=your_openai_api_key
ANTHROPIC_API_KEY=your_anthropic_api_key
GEMINI_API_KEY=your_gemini_api_key
GROQ_API_KEY=your_groq_api_key
OLLAMA_HOST=http://localhost:11434
```

### 4. データベースのセットアップ

```bash
rails db:create
rails db:migrate
```

### 5. Wordファイルの設置

新会計法に基づくリース判定の基準となるWordファイルを以下のパスに配置します：

```
config/lease_assessment_criteria.docx
```

### 6. サーバーの起動

```bash
rails server
```

アプリケーションは http://localhost:3000 でアクセスできます。

## 使用方法

1. トップページから「新規契約書アップロード」ボタンをクリック
2. 契約書のPDFまたは画像ファイルをアップロード
3. システムが自動的にテキスト抽出とリース判定を実行
4. 処理が完了したら、契約書の詳細ページで結果を確認
5. 抽出テキストの修正が必要な場合は、項目をクリックして編集
6. 編集後、自動的にリース判定が再実行されます

## バックグラウンドジョブ

テキスト抽出とリース判定は時間がかかる処理のため、バックグラウンドジョブとして実行されます。
本番環境では以下のコマンドでSidekiqを起動してください：

```bash
bundle exec sidekiq
```

## テスト実行方法

テストスイートは以下のコマンドで実行できます：

```bash
bundle exec rspec
```

## デプロイ方法

標準的なRails アプリケーションとしてデプロイできます。例えば、Herokuへのデプロイは以下のようになります：

```bash
heroku create
git push heroku main
heroku run rails db:migrate
```

本番環境では、環境変数を適切に設定し、バックグラウンドジョブ処理のためのワーカープロセスを確保してください。

## サポートするLLMプロバイダー

* OpenAI (GPT-4 Vision)
* Anthropic (Claude)
* Google (Gemini)
* Groq
* Ollama

LLMプロバイダーはアプリケーション上部のドロップダウンメニューから選択できます。

## 開発者向け情報

* モデル: Contract, ContractItem, LeaseAssessment
* コントローラー: Contracts, ContractItems, LeaseAssessments, Api::Llm
* サービス: LlmService, OpenaiService, ClaudeService, GeminiService, GroqService, OllamaService
* ジョブ: ProcessContractJob, ReassessLeaseJob