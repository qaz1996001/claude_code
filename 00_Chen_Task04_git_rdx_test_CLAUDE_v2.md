# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**專案名稱**: Brain Parcellation AI System (rdx_test)
**用途**: 醫學影像 AI 推論系統，處理 DICOM 影像進行腦部分割、動脈瘤偵測、WMH 分割
**技術棧**: Python 3.10+, FastAPI, TensorFlow, RabbitMQ (funboost), Redis, PostgreSQL

---

## Development Commands

### 環境設定
```bash
# 安裝依賴
uv sync

# 啟動 conda 環境（TensorFlow）
conda activate tf_2_14
```

### 執行服務
```bash
# Backend API
export PYTHONPATH=$(pwd) && python3 backend/app/main.py

# Task Worker
export PYTHONPATH=$(pwd) && python3 funboost_cli_user.py

# Infrastructure
docker-compose up -d
```

### Git 工作流
```bash
git checkout -b feature/[name]
git commit -m "feat(module): description"
```

---

## Verification Commands

**🎯 核心原則**: 每次修改後，Claude 必須執行驗證

### 必執行驗證
```bash
# 1. 型別檢查（必須 0 錯誤）
uvx ty check backend/app/<module>/
uvx ty check code_ai/<module>/

# 2. Lint（自動修復）
uvx ruff check backend/app/<module>/ --fix
uvx ruff check code_ai/<module>/ --fix

# 3. 格式化
uvx ruff format backend/app/<module>/
uvx ruff format code_ai/<module>/

# 4. 測試
pytest tests/contract/
pytest tests/unit/
```

### 驗證清單
- [ ] `ty check` 通過（0 錯誤）
- [ ] `ruff check` 通過
- [ ] `ruff format` 無變更
- [ ] 相關測試通過

---

## Anti-Patterns & Learnings

**📝 活文件規則**: Claude 犯錯時立即新增記錄

### 錯誤行為紀錄

| 日期 | ❌ 錯誤行為 | ✅ 正確做法 |
|------|------------|------------|
| - | Import 用 `app.` 前綴 | 用 `backend.app.` 前綴 |
| - | Optional 參數不處理 None | 用 `or ""` 或型別收窄 |
| - | Dict 用 `Dict[str, str]` | 用 `Dict[str, Any]` 處理巢狀結構 |
| - | 信任 DB 路徑格式 | 驗證並修正路徑層級（study/series）|
| - | 建立新 GPU queue | 用 `task_pipeline_inference`（qps=1）|

### 禁止事項

- ❌ 建立獨立 GPU task queue（會造成 GPU 衝突）
- ❌ 信任 DB 路徑格式不驗證（歷史資料可能是 study-level）
- ❌ 跳過型別檢查
- ❌ 不處理 Optional 參數的 None 情況

### 關鍵限制

**GPU 互斥模式**（新 GPU 任務必讀）:
- 所有 GPU 推論必須用 `task_pipeline_inference` 統一入口
- `qps=1` 提供自然的 GPU 互斥（無需 Redis lock）
- 資料結構決定行為：`'series_uids' in func_params` → Series Level

**路徑層級**（常見錯誤）:
- Study Level: `{BASE}/{study_uid}/`
- Series Level: `{BASE}/{study_uid}/{series_uid}/`
- 修正路徑問題時，檢查所有產生相同輸出的函數

---

## Architecture

### 三層架構

```
┌─────────────────────────────────────────┐
│ Backend Layer (backend/app/)            │ ← FastAPI REST API
├─────────────────────────────────────────┤
│ Worker Layer (code_ai/task/)            │ ← Funboost + RabbitMQ
├─────────────────────────────────────────┤
│ Pipeline Layer (code_ai/pipeline/)      │ ← TensorFlow 推論
└─────────────────────────────────────────┘
```

### 資料流

```
DICOM → Backend API → RabbitMQ → Worker → AI Pipeline → DICOM-SEG
           ↓                                    ↓
        PostgreSQL                         Orthanc/Platform
```

### 核心模組

| 目錄 | 用途 |
|------|------|
| `backend/app/<module>/` | FastAPI 模組（routers, service, schemas）|
| `code_ai/task/` | Funboost 任務（task_pipeline_inference）|
| `code_ai/pipeline/` | AI 推論管線（aneurysm, wmh, synthseg）|
| `backend/app/config/` | 集中化設定（loader.py 是唯一讀取環境變數處）|

### DWI 分割架構

```
MRI 機器輸出           dcm2niix 轉換           AI 模型輸入
┌─────────────┐      ┌──────────────┐      ┌──────────────┐
│ DWI series  │  →   │ 依 b-value   │  →   │ DWI0.nii.gz  │
│ (b=0,1000)  │      │ 分割         │      │ DWI1000.nii  │
└─────────────┘      └──────────────┘      └──────────────┘
```

**注意**: Backend 收到 2 series → 轉換後變 3 series（這是正確行為）

---

## Error Handling

### 錯誤上下文優先模式

```python
def _task_series_pipeline_inference(func_params):
    # Step 0: 先提取錯誤上下文（不會拋出例外）
    ctx = _extract_error_context(func_params)

    try:
        # 業務邏輯...
    except Exception as e:
        return _handle_series_error(ctx, e, "Exception")
```

### 例外類別

| 例外 | 說明 | 處理 |
|------|------|------|
| `ValueError` | 參數驗證失敗 | DCOP 事件 + 平台通知 |
| `AssertionError` | 斷言失敗 | DCOP 事件 + 平台通知 |

### 常見錯誤

| 錯誤 | 原因 | 解決 |
|------|------|------|
| Import 路徑錯誤 | 用 `app.` 而非 `backend.app.` | 修正前綴 |
| GPU 衝突 | 建立獨立 GPU queue | 用 `task_pipeline_inference` |
| 路徑層級錯誤 | DB 資料是 study-level | 驗證並附加 series_uid |

---

## References

| 文件 | 說明 |
|------|------|
| `docs/API_REFERENCE.md` | API 文件 |
| `docs/adr/` | 架構決策紀錄 |
| `openspec/changes/` | 變更管理 |
| Serena Memory | `series-level-path-debugging-lessons.md` |

---

**最後更新**: 2025-02-02
