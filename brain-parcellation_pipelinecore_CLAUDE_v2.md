# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**專案名稱**: pipelinecore
**用途**: ML/推論管線框架，提供 GPU 資源管理與 TensorFlow 整合
**技術棧**: Python 3.10+, TensorFlow, pynvml, uv

---

## Development Commands

### 環境設定
```bash
# 安裝依賴
uv sync

# 啟動虛擬環境
source .venv/bin/activate  # Linux/macOS
.venv\Scripts\activate     # Windows

# 執行
pipelinecore
# 或
python -m pipelinecore
```

---

## Verification Commands

**🎯 核心原則**: 每次修改後，Claude 必須執行驗證

### 必執行驗證
```bash
# 1. 型別檢查
uvx ty check src/

# 2. Lint
uvx ruff check src/ --fix

# 3. 格式化
uvx ruff format src/
```

### 驗證清單
- [ ] `ty check` 0 錯誤
- [ ] `ruff check` 通過
- [ ] `ruff format` 無變更

### 備註
⚠️ 目前尚無測試套件，未來應新增

---

## Anti-Patterns & Learnings

**📝 活文件規則**: Claude 犯錯時立即新增記錄

### 錯誤行為紀錄

| 日期 | ❌ 錯誤行為 | ✅ 正確做法 |
|------|------------|------------|
| - | 忽略 Generic 型別參數 | 用 `BasePipeline[InputT, PreparedT, InferenceT, OutputT]` |
| - | 不處理 GPU OOM | 使用 `GpuResourceManager` + `GPUMemoryError` |
| - | 多繼承順序錯誤 | `TensorflowPipelineMixin` 必須在 `BasePipeline` 之前 |
| - | 重複建立 logger | 用 `LogManager.create_logger()` 防止重複 handler |

### 禁止事項

- ❌ 直接使用 TensorFlow 而不透過 `TensorflowPipelineMixin`
- ❌ 跳過 GPU 可用性檢查（在多管線環境會造成 OOM）
- ❌ 變更 `PipelineContext` 狀態（是 immutable dataclass）

---

## Architecture

### Template Method Pattern
```
execute()
  ├── before_run()
  ├── prepare()         # InputT → PreparedT
  ├── run_inference()   # PreparedT → InferenceT
  ├── postprocess()     # InferenceT → OutputT
  └── after_run()
```

### 核心元件

| 元件 | 用途 |
|------|------|
| `BasePipeline` | 泛型管線基類（base.py:189-198）|
| `PipelineContext` | 共享執行上下文（immutable）|
| `GpuResourceManager` | GPU 監控與設定（base.py:72-134）|
| `TensorflowPipelineMixin` | GPU 依賴管線的 Mixin |
| `LogManager` | 結構化日誌工廠 |
| `FileStager` | 檔案暫存工具 |

### 例外類別
- `PipelineError` - 一般管線錯誤
- `GPUMemoryError` - GPU 容量/可用性問題

---

## Error Handling

### 常見錯誤

| 錯誤 | 原因 | 解決 |
|------|------|------|
| `GPUMemoryError` | GPU 記憶體不足 | 調整 `usage_threshold`，或等待資源釋放 |
| Logger 重複輸出 | 多次呼叫 create_logger | LogManager 已處理，檢查是否自行建立 handler |
| 型別錯誤 | 未正確定義 Generic 參數 | 確保 4 個型別參數都有定義 |

### GPU 管理最佳實踐
```python
GpuResourceManager(
    gpu_index=0,
    usage_threshold=0.9,      # 最大使用率
    usage_check_enabled=True, # 多管線環境必開
    max_checks=10,
    check_interval=5
)
```

---

## References

| 文件 | 說明 |
|------|------|
| `src/pipelinecore/core/base.py` | 所有核心類別定義 |
| `src/pipelinecore/core/__init__.py` | Public API exports |

---

**最後更新**: 2025-02-02
