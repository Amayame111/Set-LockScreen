# Windows 鎖定畫面桌布設定工具

在無法使用「設定 → 個人化」介面的情況下（例如 Windows 尚未啟用），透過登錄檔政策指定鎖定畫面背景圖，並停用 Windows 焦點（Spotlight）輪播。

檔案：`set-lockscreen.bat`

---

## 需求

- Windows 10 / 11
- 系統管理員帳號（腳本會自行請求提權）
- 圖片檔：jpg / png / bmp / webp / avif / heic / gif / tif

---

## 使用方式

### 方式一：拖曳（建議）

把圖片檔直接拖到 `set-lockscreen-en.bat` 的**檔案圖示**上放開。

### 方式二：執行後輸入

雙擊執行，視窗出現後把圖片拖進**視窗內**，按 Enter。也可以貼上路徑（對圖片按 `Ctrl+Shift+C` 可複製路徑）。

> 請直接雙擊執行，不要用「以系統管理員身分執行」。腳本會在輸入完成後才提權，這樣輸入階段的視窗才接受拖曳。

接著按 UAC 的「是」，完成後**登出重新登入或重新開機**即可生效。

### 還原預設

執行腳本，在路徑提示處輸入 `reset` 後按 Enter。會刪除政策機碼、恢復焦點輪播、清除複製的圖片。

---

## 運作原理

1. 用 WIC 解碼來源圖片，統一轉存為 `C:\ProgramData\LockScreen\lockscreen.jpg`（24-bit、品質 92，寬度超過 3840px 會等比縮小）
2. 寫入兩組機制的登錄檔值：
   - `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP`
   - `HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization`
3. 停用 Windows 焦點，避免蓋過設定：
   - `HKCU\...\ContentDeliveryManager` 的三個值

圖片放在 `C:\ProgramData\` 而非使用者資料夾，是因為登入畫面由 SYSTEM 執行，讀不到尚未解密的使用者設定檔。

---

## 注意事項

- **設定會被鎖住**：CSP 屬於管理政策，套用後即使日後啟用 Windows，個人化介面的鎖定畫面選項也會呈灰色。要恢復請執行 `reset`。
- **網域／Intune 環境請先問 IT**：`PersonalizationCSP` 正是 MDM 下發政策的位置，可能被判定為干擾管理，且下次政策同步時會被覆蓋。
- **可能觸發防毒警告**：bat 呼叫 PowerShell 提權、寫入 HKLM 政策路徑，都是啟發式掃描關注的行為。腳本沒有繞過任何權限檢查——`Start-Process -Verb RunAs` 走的是正規 UAC 流程，標準使用者沒有管理員密碼就無法通過。
- **原圖可自由刪除**：腳本會複製並轉存一份，但想換圖仍需重新執行。
- **這是使用者自行設定，不是啟用 Windows 的替代方案**，也不影響啟用狀態或浮水印。

---

## 已知限制

- 一次只處理一個檔案
- 腳本自身路徑含單引號（`'`）時，提權會失敗
- WebP 解碼依賴系統內建編解碼器；若缺少，可在 Microsoft Store 安裝「Web 影像擴充功能」
