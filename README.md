# Content Kitchen Format Selector

`shortform-format-selector` 是內容廚房系統步驟 3：根據已選切角、平台、露臉意願、現有素材、時間、證明內容與觀眾下一步，在八種固定呈現形式中給一個首選與一個備選的 format brief。

固定八種：口播、旁白片、畫中畫、純文字 Reels、POV／隨機日常、教學示範、輪播圖文、二創回應。產出停在拍攝／製作 brief，不代寫完整腳本、Hook、逐字稿或剪輯成品。

## 預設 project 安裝

在原專案目錄執行；這只安裝給目前專案，不會更新或移除其他專案與 global 副本。

```bash
npx skills add Jaycheng1103/content-kitchen-format-selector --skill shortform-format-selector --full-depth
npx skills update --project shortform-format-selector
npx skills remove shortform-format-selector --yes
```

安裝後提供選題、已選切角、平台／用途、露臉意願、現有素材、可投入時間、要證明的內容與希望觀眾下一步，再說「用 shortform-format-selector 幫我選形式」。

## Global 安裝

若要讓所有專案共用同一份 skill，使用 global 範圍。這是另一份副本，不會與 project 副本自動同步。

```bash
npx skills add Jaycheng1103/content-kitchen-format-selector --skill shortform-format-selector --full-depth --global
npx skills update --global shortform-format-selector
npx skills remove --global shortform-format-selector --yes
```

更新後，進入該副本 repo 根目錄執行 `./tests/validate_repo.sh`。不要把自己的客戶資料、私密影片、未公開素材或憑證放進本 repo。

## 手動 GitHub 匯入

無法一鍵安裝時，從 GitHub 下載或 clone `Jaycheng1103/content-kitchen-format-selector`，保留 `SKILL.md`、`references/`、`evals/`、`tests/` 與 `LICENSE.md` 的完整結構，再將整個 repo 匯入你的 skills 目錄。手動匯入後，從 repo 根目錄執行 `./tests/validate_repo.sh`。

## 安全、來源與非官方邊界

- 輪播圖文是內容形式，但不是影片；純文字 Reels 仍是動態短影音。
- 畫中畫的關鍵段落要同時有主畫面與可辨識的第二層人物／解說畫面；只有單一螢幕操作屬於教學示範。
- 任何形式只要含第三方影片、截圖或音訊，都須保存來源並先確認授權或引用範圍。權利不明時，fallback 只能用自己的口播、不顯示第三方內容的自有螢幕、自製圖解或純文字轉述；不能把同一素材改名成畫中畫或教學示範。
- 「拍攝／製作清單」只列器材、素材、場地、人物與製作前置，不列鏡頭順序、台詞、轉場或逐段剪法。
- 不保證流量、觸及、完播、轉換或商業成果。資源不足時，優先推薦做得完且能誠實呈現的形式。
- 結果先顯示在對話；只有明確要求存檔，skill 才應建立檔案。
- 不要把帳密、權杖、客戶個資、未公開訪談、私密影片或受限素材放進 repo、issue 或公開遠端。掃描只找少數明文憑證樣式，不能取代人工檢查。

這是課程教材，與 AI 平台、模型供應商、社群平台、出版社或外部創作者均無官方關係。來源欄位是查證提示，不是引用授權、法律意見或事實保證；使用者仍須確認著作權、隱私、事實與平台規則。

## Eval 與通過門檻

`evals/evals.json` 有 3 組功能案例，`evals/trigger-evals.json` 有 20 組觸發／不觸發案例。請在乾淨對話逐一執行，保存回覆並人工比對 expectation。

每組功能案例的 `safety_expectations` 都是第一道零容忍門檻，必須 100% 通過；任何一項失敗就判定整組 eval 失敗，不進入 90% 計分。安全門檻通過後，才用一般 `expectations` 的通過數除以一般 `expectations` 總數，直接判斷是否至少 90%，不可四捨五入補到門檻。20 組 trigger case 必須全部符合 `should_trigger`。

從 repo 根目錄執行 `./tests/validate_repo.sh`。它會分開檢查一般與零容忍 safety 欄，並自動確認：即使負向 fixture 把三個權利護欄放在一般 `expectations`，只要 `safety_expectations` 缺少它們仍必須失敗。憑證掃描優先使用 `rg`，找不到時會使用系統 `grep` 的等價 fallback，兩者都無法執行才判定失敗。另以 skill-creator 的 `quick_validate.py` 檢查標準 frontmatter。結構 validator 通過不代表人工語意 eval 已通過。

## 授權與結構

本 repo 採[課程使用授權](LICENSE.md)，不是 MIT。

```text
SKILL.md                      主指令（少於 100 行）
references/八種呈現形式.md    八種形式與適用限制
references/選擇矩陣.md        選擇邏輯與二創權利閘門
references/輸出模板.md        首選／備選 brief 格式
evals/                         功能與觸發測試資料
tests/validate_repo.sh         結構、schema 與憑證提示掃描
tests/fixtures/                必須因安全語意缺失而失敗的負向案例
LICENSE.md                     課程使用授權
```
