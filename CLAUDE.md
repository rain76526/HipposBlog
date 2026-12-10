# Hippo's Journal（Jekyll + GitHub Pages）

- 分支 `gh-pages` 推上去 = 直接上線。功能先在 `pm/...` 分支做，合併上線前要先問使用者。
- 使用者會在多台電腦與 GitHub 網頁上編輯：改文章或設定前**先 `git pull`**。
- 本機預覽：Ruby 在 `C:\Ruby33-x64\bin`，`bundle exec jekyll serve`；本機沒有 `site.github.url`，需用專案外的暫存 config 覆蓋。

## 寫文章格式（完整說明與範本：`docs/post-template.md`）

- 檔名 `_posts/YYYY-MM-DD-標題.md`：日期要有年月日、標題無空格、副檔名 `.md`。違反的檔案 Jekyll 會直接略過，網站上看不到。
- front matter 必填：`layout: post`、`title`、`categories`（`travel` 或 `code`）。封面 `image` 選填。
- 貼圖一律 `![說明](網址)`，不可漏 `!`，不可只貼裸網址。
- Cloudinary 圖片貼原始網址即可，網站會自動加 `f_auto,q_auto,c_limit,w_1200`（`_includes/cloudinary.html`）。不要手動加 `w_`/`f_auto`/`q_auto`。
- 馬賽克圖：`/image/upload/e_pixelate_region:強度,x_,y_,w_,h_/v版本/檔名`，座標用原圖像素；縮圖參數由網站接在馬賽克之後。

## 新增或修改 `_posts` 後

先跑 `powershell -File scripts/check-posts.ps1`（只讀、只回報，有錯誤時 exit code 非 0），修正後再 commit。
