# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**專案名稱**: brain-cmb (Cerebral Microbleed Detection)
**用途**: 處理 SWAN/SWI MRI 影像進行 CMB 偵測，輸出 DICOM-SEG 格式供臨床平台審閱
**技術棧**: Python 3.10+, ONNX Runtime, TensorFlow (optional), pipelinecore

---

## Development Commands

### 環境設定
```bash
# 安裝依賴
uv sync

# 執行 CMB 偵測
python -m brain_cmb.detection.run_inference \
    --swan swan.nii.gz \
    --synthseg synthseg.nii.gz \
    --output-dir output/ \
    --backend onnx

# 產生 DICOM-SEG
python -m brain_cmb.dicomseg \
    --id study_id \
    --path_dcms dicom/study_id/SWAN \
    --path_nii output/Pred_CMB.nii.gz \
    --path_dcmseg_output output/
```

---

## Verification Commands

**🎯 核心原則**: 每次修改後，Claude 必須執行驗證

### 必執行驗證
```bash
# 1. Lint（自動修復）
uvx ruff check src --fix

# 2. 格式化
uvx ruff format src

# 3. 型別檢查
uvx ty check src
```

### 驗證清單
- [ ] `ruff check` 通過
- [ ] `ruff format` 無變更
- [ ] `ty check` 0 錯誤

---

## Anti-Patterns & Learnings

**📝 活文件規則**: Claude 犯錯時立即新增記錄

### 錯誤行為紀錄

| 日期 | ❌ 錯誤行為 | ✅ 正確做法 |
|------|------------|------------|
| - | 直接 import TensorFlow | Lazy import（延遲 GPU 初始化）|
| - | 忽略 Backend Protocol | 實作完整 `CMBDetectionBackend` 介面 |
| - | Builder 重複程式碼 | 用 Template Method + `_transform_main_seg_slice()` |
| - | 函數超過 30 行 | 拆分為多個小函數（Linus 原則）|

### 禁止事項

- ❌ 函數超過 30 行（Linus 原則）
- ❌ 在 module-level import ML 框架（會過早初始化 GPU）
- ❌ 跳過 Five-Tier Schema（Config → Input → Prepared → Inference → Output）

---

## Architecture

### 偵測管線流程
```
SWAN Image → Prepare → Model1 (UNet) → Model2 (FP Reduction) → CMB Mask + JSON
```

### Five-Tier Schema Pattern
| Tier | 用途 |
|------|------|
| `DetectionConfig` | 凍結設定（模型路徑、閾值）|
| `DetectionInput` | 使用者輸入路徑 |
| `DetectionPrepared` | 預處理資料（arrays, masks）|
| `DetectionInference` | 推論結果 |
| `DetectionOutput` | 最終輸出路徑 |

### Backend Protocol
```python
def load_models(config, gpu_index) -> None
def sliding_window_inference(inputs, brain_mask, config) -> np.ndarray
def classify_objects(image_arr, pred_map, spacing, config) -> tuple
def cleanup() -> None
```

---

## Error Handling

### 常見錯誤

| 錯誤 | 原因 | 解決 |
|------|------|------|
| GPU OOM | 推論時記憶體不足 | 降低 batch size 或使用 CPU |
| DICOM-SEG 座標錯誤 | 正向/反向 slice indexing | 用對應的 Builder（Review/NewReview）|
| Model not found | ONNX 模型路徑錯誤 | 檢查 `--model1`, `--model2` 參數 |

---

## References

| 文件 | 說明 |
|------|------|
| `pipelinecore` | 共用管線框架 |
| `src/brain_cmb/detection/schema.py` | Five-Tier dataclass 定義 |
| `src/brain_cmb/dicomseg/builder.py` | Template Method 實作 |

---

**最後更新**: 2025-02-02
