import * as pdfjs from 'pdfjs-dist';

// PDF.js設定
pdfjs.GlobalWorkerOptions.workerSrc = 'pdfjs-dist/build/pdf.worker.js';

document.addEventListener('turbo:load', () => {
  const pdfContainer = document.getElementById('pdf-container');
  
  if (pdfContainer) {
    initializePdfViewer(pdfContainer);
  }
});

async function initializePdfViewer(container) {
  const pdfUrl = container.dataset.pdfUrl;
  const contractItems = JSON.parse(container.dataset.contractItems || '[]');
  
  // PDFを読み込む
  try {
    const pdfDoc = await pdfjs.getDocument(pdfUrl).promise;
    const pdfPages = [];
    const currentScale = 1.5;
    
    // コンテナをクリア
    container.innerHTML = '';
    
    // ページコンテナを作成
    for (let i = 1; i <= pdfDoc.numPages; i++) {
      const pageContainer = document.createElement('div');
      pageContainer.className = 'relative mb-4';
      pageContainer.dataset.page = i;
      
      const canvas = document.createElement('canvas');
      canvas.className = 'pdf-page';
      canvas.dataset.page = i;
      
      const highlightLayer = document.createElement('div');
      highlightLayer.className = 'highlight-layer absolute top-0 left-0 pointer-events-none';
      highlightLayer.dataset.page = i;
      
      pageContainer.appendChild(canvas);
      pageContainer.appendChild(highlightLayer);
      container.appendChild(pageContainer);
      
      pdfPages.push({
        pageNum: i,
        canvas,
        highlightLayer,
        rendered: false
      });
    }
    
    // 表示されているページをレンダリング
    renderVisiblePages();
    
    // スクロールイベントリスナーを追加
    container.addEventListener('scroll', renderVisiblePages);
    
    // 項目ハイライト機能をセットアップ
    setupItemHighlighting(contractItems, pdfPages, currentScale);
    
    // 項目編集機能をセットアップ
    setupItemEditing();
    
    function renderVisiblePages() {
      pdfPages.forEach(page => {
        if (!page.rendered && isElementInViewport(page.canvas)) {
          renderPage(page.pageNum);
        }
      });
    }
    
    async function renderPage(pageNum) {
      const page = await pdfDoc.getPage(pageNum);
      const pageIndex = pageNum - 1;
      const viewport = page.getViewport({ scale: currentScale });
      const canvas = pdfPages[pageIndex].canvas;
      const context = canvas.getContext('2d');
      
      canvas.height = viewport.height;
      canvas.width = viewport.width;
      
      // ハイライトレイヤーのサイズを更新
      const highlightLayer = pdfPages[pageIndex].highlightLayer;
      highlightLayer.style.width = `${viewport.width}px`;
      highlightLayer.style.height = `${viewport.height}px`;
      
      // PDFページをレンダリング
      await page.render({
        canvasContext: context,
        viewport: viewport
      }).promise;
      
      // このページのハイライトを追加
      addHighlightsForPage(pageNum, viewport, contractItems, pdfPages[pageIndex].highlightLayer);
      
      pdfPages[pageIndex].rendered = true;
    }
  } catch (error) {
    console.error('PDFの読み込みエラー:', error);
    container.innerHTML = `<div class="p-4 text-red-500">PDFの読み込み中にエラーが発生しました: ${error.message}</div>`;
  }
}

function addHighlightsForPage(pageNum, viewport, contractItems, highlightLayer) {
  // 既存のハイライトをクリア
  highlightLayer.innerHTML = '';
  
  // 契約項目に基づいてハイライトを追加
  contractItems.forEach(item => {
    // 実際のプロジェクトでは、ページ番号のチェックが必要
    // このサンプルでは単純化のため、すべての項目が1ページ目にあると仮定
    if (pageNum === 1) {
      const highlight = document.createElement('div');
      highlight.className = 'absolute border-2 border-blue-500 bg-blue-200 bg-opacity-30 transition-all duration-200';
      highlight.dataset.id = item.id;
      
      // 座標に基づいて位置とサイズを設定
      highlight.style.left = `${item.x_coordinate * viewport.scale}px`;
      highlight.style.top = `${item.y_coordinate * viewport.scale}px`;
      highlight.style.width = `${item.width * viewport.scale}px`;
      highlight.style.height = `${item.height * viewport.scale}px`;
      
      highlightLayer.appendChild(highlight);
    }
  });
}

function setupItemHighlighting(contractItems, pdfPages, currentScale) {
  // サイドバーの項目にホバー時のハイライト
  document.querySelectorAll('.contract-item').forEach(item => {
    item.addEventListener('mouseenter', function() {
      const itemId = this.dataset.id;
      highlightItem(itemId, true, pdfPages);
    });
    
    item.addEventListener('mouseleave', function() {
      const itemId = this.dataset.id;
      highlightItem(itemId, false, pdfPages);
    });
  });
}

function highlightItem(itemId, isHighlighted, pdfPages) {
  // PDFのハイライトを更新
  document.querySelectorAll(`.highlight-layer div[data-id="${itemId}"]`).forEach(highlight => {
    if (isHighlighted) {
      highlight.classList.add('border-yellow-500', 'bg-yellow-200', 'bg-opacity-50');
      highlight.classList.remove('border-blue-500', 'bg-blue-200', 'bg-opacity-30');
    } else {
      highlight.classList.remove('border-yellow-500', 'bg-yellow-200', 'bg-opacity-50');
      highlight.classList.add('border-blue-500', 'bg-blue-200', 'bg-opacity-30');
    }
  });
  
  // サイドバーの項目を更新
  const itemElement = document.querySelector(`.contract-item[data-id="${itemId}"]`);
  if (itemElement) {
    if (isHighlighted) {
      itemElement.classList.add('bg-yellow-50');
      itemElement.classList.remove('hover:bg-gray-50');
    } else {
      itemElement.classList.remove('bg-yellow-50');
      itemElement.classList.add('hover:bg-gray-50');
    }
  }
}

function setupItemEditing() {
  // 編集ボタン
  document.querySelectorAll('.edit-button').forEach(button => {
    button.addEventListener('click', function() {
      const itemId = this.dataset.id;
      const itemElement = document.querySelector(`.contract-item[data-id="${itemId}"]`);
      const form = itemElement.querySelector('.edit-form');
      const valueElement = itemElement.querySelector('.item-value');
      
      valueElement.classList.add('hidden');
      form.classList.remove('hidden');
    });
  });
  
  // 編集値を保存
  document.querySelectorAll('.edit-form').forEach(form => {
    form.addEventListener('submit', function(e) {
      e.preventDefault();
      
      const itemId = this.closest('.contract-item').dataset.id;
      const value = this.querySelector('input[name="value"]').value;
      
      // CSRFトークンを取得
      const csrfToken = document.querySelector('meta[name="csrf-token"]').content;
      
      fetch(`/contract_items/${itemId}`, {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': csrfToken
        },
        body: JSON.stringify({
          contract_item: {
            value: value
          }
        })
      })
      .then(response => response.json())
      .then(data => {
        if (data.success) {
          const itemElement = document.querySelector(`.contract-item[data-id="${itemId}"]`);
          const valueElement = itemElement.querySelector('.item-value');
          const form = itemElement.querySelector('.edit-form');
          
          // 表示を更新
          valueElement.textContent = value;
          valueElement.classList.remove('hidden');
          form.classList.add('hidden');
          
          // リース再評価が開始されたことを通知
          if (data.reassessment_triggered) {
            const notification = document.createElement('div');
            notification.className = 'fixed bottom-4 right-4 bg-blue-500 text-white p-4 rounded shadow-lg z-50';
            notification.textContent = 'リース評価を再計算中...';
            document.body.appendChild(notification);
            
            // 3秒後に通知を削除
            setTimeout(() => {
              notification.remove();
              // ページをリロード
              window.location.reload();
            }, 3000);
          }
        } else {
          alert('項目の更新中にエラーが発生しました: ' + data.errors.join(', '));
        }
      })
      .catch(error => {
        console.error('Error:', error);
        alert('項目の更新中にエラーが発生しました');
      });
    });
  });
}

function isElementInViewport(el) {
  const rect = el.getBoundingClientRect();
  const parentRect = el.parentElement.getBoundingClientRect();
  
  return (
    rect.top >= parentRect.top - rect.height &&
    rect.bottom <= parentRect.bottom + rect.height
  );
}