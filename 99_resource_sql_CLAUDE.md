# SQL 資源專案

## 專案概述
MES（製造執行系統）開發用的 SQL 腳本、預存程序與資料庫文件。

## 資料庫命名規則

### 資料表（Tables）
格式：`{系統代碼}_{功能}_{子功能}_{後綴}`

| 後綴 | 類型 | 說明 |
|------|------|------|
| `bt` | 基本表 (Base Table) | 主要資料表 |
| `bth` | 基本表歷史 (Base Table History) | 歷史/歸檔資料表 |
| `tt` | 暫存表 (Temp Table) | 暫時處理用資料表 |
| `rt` | 即時表 (Real-time Table) | 即時資料表 |
| `st` | 彙總表 (Summary Table) | 彙總資料表 |

範例：
- `dcop_collect_bt` - 資料收集基本表
- `dcop_collect_bth` - 資料收集歷史表
- `ker_wip_rt` - Kernel WIP 即時表
- `ker_sum_st` - Kernel 彙總表
- `dcop_collect_tt1` - 資料收集暫存表

### 檢視表（Views）
格式：`{系統代碼}_{功能}_{子功能}_{後綴}`

| 後綴 | 類型 |
|------|------|
| `uv` | 使用者定義檢視表 (User-defined View) |
| `uvh` | 使用者定義檢視表（歷史） |
| `bv` | 基本檢視表 (Base View) |

範例：
- `oee_tool_sch_uvh`
- `dm_part_mold_powder_bv`

### 預存程序（Stored Procedures）
格式：`{系統代碼}_{功能}_{子功能}_sp`

### 函數（Functions）
格式：`fn_{功能}_{子功能}`

範例：`fn_create_lot_id`

### 備份與棄用資料表
- 備份：`{原始名稱}_{YYMMDD}`（例如：`dcop_collect_bt_191115`）
- 棄用：`x_{原始名稱}`（刪除前先加上 `x_` 前綴，避免誤刪）

## 主要資料庫表格

### 資料收集（`dcop_collect_*`）
- `dcop_collect_bt`：每秒生產資料（360 個數值欄位 + 10 個字串欄位）
- `dcop_collect_ct`：生產週期層級彙總資料
- `dcop_collect_bth/cth`：歷史歸檔

### 事件追蹤（`dcop_event_*`）
- `dcop_event_bt`：機台事件與狀態變更
- `dcop_event_code_bt`：事件代碼定義

### 組態設定（`dcop_conf_*`、`dcop_param_*`）
- `dcop_conf_bt`：工具/機台組態
- `dcop_param_tool_bt`：工具特定參數

## 程式碼規範

### SQL 風格
- SQL 關鍵字使用大寫（SELECT、FROM、WHERE 等）
- 資料表/欄位名稱使用小寫加底線
- 巢狀查詢和 JOIN 子句要縮排
- 多表查詢一律使用資料表別名

### 預存程序規範
- 包含標頭註解（作者、日期、用途）
- 資料修改使用交易處理
- 包含 TRY/CATCH 錯誤處理
- 記錄輸入/輸出參數

## 檔案結構
```
sql/
├── scratch.sql          # 工作/測試查詢
├── drop_scratch.sql     # 清理腳本
├── stored_procedure.sql # 預存程序定義
├── ref/                 # 參考資料
└── *.ppt               # 命名規則文件
```

## 常見作業

### 建立新資料表
1. 遵循命名規則：`{系統}_{功能}_bt`
2. 包含稽核欄位：`create_time`、`update_time`、`create_user`
3. 根據查詢模式定義適當索引

### 歸檔資料
1. 建立歷史表：`{原始}_bth`
2. 刪除/更新前先插入歷史表
3. 維護參照完整性

### 棄用物件
1. 加上 `x_` 前綴重新命名：`x_{原始名稱}`
2. 等待確認期間
3. 確認無誤後再刪除物件

## 環境說明
- 主要資料庫：MES OMI（製造執行系統 - 作業管理介面）
- 高頻率資料收集（每秒粒度）
- 支援多層次資料彙總
