# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**brain-cmb** is a Cerebral Microbleed (CMB) detection pipeline for neuroimaging. It processes SWAN/SWI MRI images to detect and classify CMB lesions, then exports results to DICOM-SEG format for clinical review platforms.

## Development Commands

```bash
# Install dependencies (using uv)
uv sync

# Run CMB detection pipeline
python -m brain_cmb.detection.run_inference \
    --swan swan.nii.gz \
    --synthseg synthseg.nii.gz \
    --output-dir output/ \
    --model1 /path/to/cmb_unet_64_model.onnx \
    --model2 /path/to/cmb_unet_26_model_300.onnx \
    --backend onnx

# Generate DICOM-SEG from detection results
python -m brain_cmb.dicomseg \
    --id study_id \
    --path_dcms dicom/study_id/SWAN \
    --path_nii output/Pred_CMB.nii.gz \
    --path_dcmseg_output output/

# Regenerate JSON only (skip DICOM-SEG creation)
python -m brain_cmb.dicomseg --json-only ...

# QA commands
uvx ruff check src --fix
uvx ruff format src
uvx ty check src
```

## Architecture

### Package Structure

```
src/brain_cmb/
├── detection/           # CMB detection pipeline
│   ├── pipeline.py      # CMBDetectionPipeline (BasePipeline implementation)
│   ├── schema.py        # Five-tier dataclass pattern
│   ├── preprocess.py    # Volume preparation
│   ├── postprocess.py   # Result saving
│   ├── run_inference.py # CLI entry point
│   └── backends/        # Multi-backend ML inference
│       ├── protocol.py  # CMBDetectionBackend protocol
│       ├── onnx/        # ONNX Runtime backend (default)
│       └── tensorflow/  # TensorFlow backend
├── dicomseg/            # DICOM-SEG generation
│   ├── builder.py       # Platform JSON builders
│   ├── schema/cmb.py    # CMB-specific Pydantic models
│   └── __main__.py      # CLI entry point
├── platform/            # External platform integration
│   ├── radax_json.py    # RADAX format generation
│   ├── upload_dicom.py  # DICOM upload utilities
│   └── upload_json.py   # JSON upload utilities
└── core/                # Shared utilities
    └── cmb.py           # CMB core functions
```

### Detection Pipeline Flow

```
SWAN Image → Prepare (normalize, resample) → Model1 (segmentation) → Model2 (FP reduction) → CMB Mask + JSON
```

**Two-Model Architecture**:
- **Model1 (UNet)**: Sliding window segmentation for candidate detection
- **Model2 (ResNet FPN)**: Object classification for false positive reduction

### Schema Pattern (Five-Tier)

Each pipeline follows the same dataclass pattern from `pipelinecore`:

| Tier | Purpose |
|------|---------|
| `DetectionConfig` | Frozen configuration (model paths, thresholds) |
| `DetectionInput` | User paths (swan_path, synthseg_path, output_dir) |
| `DetectionPrepared` | Preprocessed data (arrays, masks, affines) |
| `DetectionInference` | Inference results (pred_label, df_pred) |
| `DetectionOutput` | Final output paths (cmb_path, cmb_json_path) |

### Backend Protocol

All backends implement `CMBDetectionBackend` protocol:
```python
def load_models(config: DetectionConfig, gpu_index: int) -> None
def sliding_window_inference(inputs, brain_mask, config) -> np.ndarray
def classify_objects(image_arr, pred_map, spacing, config) -> tuple[pd.DataFrame, np.ndarray]
def cleanup() -> None
```

### DICOM-SEG Builder Pattern

Uses Template Method pattern for platform JSON generation:
- `ReviewCMBPlatformJSONBuilder`: Base builder with forward slice indexing
- `NewReviewCMBPlatformJSONBuilder`: Extended builder with reverse slice indexing (legacy viewer compatibility)

Hook method `_transform_main_seg_slice()` allows slice coordinate transformation without duplicating the entire builder.

## Dependencies

**Core**: pipelinecore, nibabel, numpy, pandas, pydicom, pydicom-seg
**ML**: onnxruntime-gpu (default), cupy-cuda11x
**Optional**: tensorflow (mutually exclusive with pytorch)

The project uses pipelinecore from GitHub releases for shared pipeline infrastructure.

## Code Conventions

- **Functions < 30 lines**: Following Linus's principle
- **Five-tier dataclass pattern**: Config → Input → Prepared → Inference → Output
- **Backend protocol**: All ML backends implement the same protocol interface
- **Template Method pattern**: For DICOM-SEG builders with coordinate transforms
- **Lazy imports**: ML frameworks imported inside functions to delay GPU initialization
