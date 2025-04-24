# Pin npm packages by running ./bin/importmap

pin "application", preload: true
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"

pin "pdf.js", to: "https://cdn.jsdelivr.net/npm/pdfjs-dist@3.4.120/build/pdf.min.js"
pin "pdf.worker.js", to: "https://cdn.jsdelivr.net/npm/pdfjs-dist@3.4.120/build/pdf.worker.min.js"
pin "pdfjs-dist", to: "https://cdn.jsdelivr.net/npm/pdfjs-dist@3.4.120/build/pdf.min.js"
pin "contract_viewer", to: "contract_viewer.js"