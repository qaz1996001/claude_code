<!-- OPENSPEC:START -->
# OpenSpec Instructions

These instructions are for AI assistants working in this project.

Always open `@/openspec/AGENTS.md` when the request:
- Mentions planning or proposals (words like proposal, spec, change, plan)
- Introduces new capabilities, breaking changes, architecture shifts, or big performance/security work
- Sounds ambiguous and you need the authoritative spec before coding

Use `@/openspec/AGENTS.md` to learn:
- How to create and apply change proposals
- Spec format and conventions
- Project structure and guidelines

Keep this managed block so 'openspec update' can refresh the instructions.

<!-- OPENSPEC:END -->

# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**brain-parcellation** is a neuroimaging pipeline for brain tissue segmentation and white matter parcellation. It processes NIfTI brain images through SynthSeg segmentation, then generates parcellation maps including WMH (White Matter Hyperintensity), DWI, and CMB masks.

## Development Commands

### Project Management (uv)

This project uses `uv` for Python dependency management.

```bash
# Install dependencies
uv sync

# Activate virtual environment
source .venv/bin/activate  # Linux/macOS
.venv\Scripts\activate     # Windows

# Add a dependency
uv add <package>

# Add a dev dependency
uv add --dev <package>

# Run with uv (without activating venv)
uv run python -m brain_parcellation.run.cli -i brain.nii.gz
```

### Run the CLI pipeline

```bash
python -m brain_parcellation.run.cli -i brain.nii.gz

# Run with specific modes
python -m brain_parcellation.run.cli -i brain.nii.gz --WMH          # WMH mask
python -m brain_parcellation.run.cli -i brain.nii.gz --template t.nii.gz --CMB  # CMB mode
python -m brain_parcellation.run.cli -i brain.nii.gz --template t.nii.gz --all  # All outputs
```

## Architecture

### Monorepo Structure

This repository contains two packages:
- **brain-parcellation** (root): Main parcellation application
- **pipelinecore** (`pipelinecore/`): Reusable ML pipeline framework (see `pipelinecore/CLAUDE.md`)

### Pipeline Execution Flow

The system uses a **Template Method Pattern** via `pipelinecore.core.BasePipeline`:

```
Input NIfTI → Resample (1mm) → SynthSeg → White Matter Parcellation → Masks → Restore Original Size
```

**Five Pipeline Modes** (`src/brain_parcellation/run/schema.py:19-25`):
- `SYNTHSEG`: Basic segmentation (synthseg, synthseg5, synthseg33, david)
- `WMH`: Above + WMH mask
- `DWI`: Above + DWI mask (requires template)
- `CMB`: Above + CMB mask (requires template)
- `ALL`: All outputs

### Key Modules

| Directory | Purpose |
|-----------|---------|
| `src/SynthSeg/` | SynthSeg segmentation with multi-backend support (TensorFlow/PyTorch) |
| `src/brain_parcellation/run/` | CLI and main pipeline orchestration |
| `src/brain_parcellation/bullseye/` | Depth-based white matter parcellation (concentric shells) |
| `src/brain_parcellation/david/` | White matter parcellation pipeline (integrates bullseye, CC, ECIC) |
| `src/brain_parcellation/wmh/` | White Matter Hyperintensity detection |
| `src/brain_parcellation/dwi/` | Diffusion-Weighted Imaging mask |
| `src/brain_parcellation/cmb/` | Cerebral Microbleed detection |
| `src/brain_parcellation/ecic/` | External/Internal Capsule parcellation |
| `src/brain_parcellation/corpus_callosum/` | Corpus callosum segmentation |

### SynthSeg Module

The `src/SynthSeg/` module provides brain segmentation using the SynthSeg algorithm with multi-backend support:

```
src/SynthSeg/
├── api.py              # High-level API (segment_5class, segment_33class, segment_full)
├── config.yaml         # Model paths and parameters
├── inference.py        # Core inference logic
├── preprocess.py       # Preprocessing functions
├── postprocess.py      # Post-processing functions
├── run_inference.py    # CLI runner
├── core/
│   ├── schema.py       # VolumeInput, PreparedVolume, InferenceResult, VolumeOutput, PipelineMode
│   └── config.py       # Configuration loading
├── backends/
│   ├── protocol.py     # SynthSegBackend protocol interface
│   ├── pytorch/        # PyTorch backend
│   └── tensorflow/     # TensorFlow backend
└── ext/
    ├── lab2im/         # Label to image utilities
    └── neuron/         # Neural network utilities
```

**Pipeline Modes** (`PipelineMode` enum):
- `SEG5`: 5-class tissue segmentation
- `SEG33`: 33-class brain structures
- `FULL`: Full segmentation with parcellation

**Backend Protocol**: Each backend implements `SynthSegBackend` with:
- `load_models()`: Load segmentation/parcellation models
- `run_inference()`: Execute model inference
- `cleanup()`: Release GPU resources

### David Module

The `src/brain_parcellation/david/` module provides white matter parcellation by integrating multiple sub-modules:

```
src/brain_parcellation/david/
├── pipeline.py         # DavidPipeline (BasePipeline implementation)
├── parcellation.py     # Core processing functions (process_david)
├── run_inference.py    # CLI runner
└── core/
    └── schema.py       # DavidConfig, DavidInput, DavidPrepared, DavidInference, DavidOutput
```

**Processing Steps** (`process_david` function):
1. Initial white matter parcellation
2. Corpus callosum parcellation (via `corpus_callosum` module)
3. EC/IC parcellation (via `ecic` module)
4. Revert for re-parcellation
5. Re-apply white matter parcellation
6. Bullseye depth-based shells (via `bullseye` module)
7. Merge masks (bullseye → ecic → cc)
8. Convert to david labels

**Input Modes** (`DavidInput`):
- **Composition mode**: Accepts `SynthSegOutput` from orchestrator (avoids redundant SynthSeg runs)
- **Legacy mode**: Accepts `input_path` + `output_dir` (runs SynthSeg internally)

**Shared Types**: Uses `brain_parcellation.shared.schema` for `Backend`, `BaseGpuConfig`, `NiftiMeta`, `SynthSegPaths`

### Data Flow Pattern

Each module follows the same structure:
```
module/
├── __init__.py      # Public exports
├── config.yaml      # Label mappings and parameters
├── pipeline.py      # BasePipeline implementation
├── parcellation.py  # Core processing functions
└── core/
    └── schema.py    # Config, Input, Prepared, Inference, Output dataclasses
```

### Schema Pattern (Five-Tier)

Each module uses a consistent five-tier dataclass pattern in `core/schema.py`:

| Tier | Purpose | Example |
|------|---------|---------|
| `*Config` | Frozen configuration with label mappings | `DavidConfig`, `WMHConfig` |
| `*Input` | User-provided paths and parameters | `DavidInput(input_path, output_dir)` |
| `*Prepared` | Intermediate data after `prepare()` phase | Contains `argmin`, `synthseg`, `nifti` |
| `*Inference` | Results from `run_inference()` with data flow fields | Carries forward `input_path`, `resample_path`, `argmin` |
| `*Output` | Final output paths | `DavidOutput(david_path, wm_path)` |

**Data Flow Fields Pattern**: Inference dataclasses carry forward `input_path`, `resample_path`, and `argmin` (z-index mapping) to eliminate instance variable coupling and make data flow explicit in type signatures.

### Label Mapping System

Label mappings are defined in `src/brain_parcellation/config.yaml` and loaded via `mapping.py`:
- `synseg_to_freesurfer_gm`: SynthSeg → FreeSurfer gray matter
- `gray_to_white_matter`: GM → WM labels
- `synseg_to_david`: SynthSeg → david's labeling scheme
- All mappings are hemisphere-specific (left: 1xxx/3xxx, right: 2xxx/4xxx)

### Bullseye Parcellation

The bullseye algorithm (`bullseye/parcellation.py`) creates depth-based shells:
1. Compute normalized distance from ventricles to cortex
2. Create N concentric shells (configurable `depth_number` 4-10)
3. Merge with hemisphere information
4. Apply SynthSeg labels for final parcellation

Key functions:
- `norm_dist_map()`: Distance transform between origin/destination
- `create_shells()`: Generate concentric depth layers
- `generate_wmparc()`: Propagate labels down distance gradient

### Pipeline Implementation Pattern

Uses **Composition Pattern** (TensorflowPipelineMixin is deprecated):

```python
from pipelinecore.core import BasePipeline, PipelineContext

class ModulePipeline(BasePipeline[Input, Prepared, Inference, Output]):
    def __init__(self, context: PipelineContext, config: ModuleConfig):
        super().__init__(context)
        self.config = config

    def prepare(self, payload: Input) -> Prepared:
        # Resample, run SynthSeg, compute argmin for z-index mapping

    def run_inference(self, prepared: Prepared) -> Inference:
        # Process parcellation arrays
        # Return Inference with data flow fields (input_path, resample_path, argmin)

    def postprocess(self, inference_result: Inference) -> Output:
        # Restore to original size using argmin, save files
```

### Timing System

The pipeline integrates with `pipelinecore.core.timing` for execution timing:

```python
from pipelinecore.core.timing import timed_execution, TimingCollector

# Wrap operations with timing
result, timing = timed_execution(my_function, "step_name", *args, logger=logger)

# Collect timing across pipeline
collector = TimingCollector()
collector.add(timing)
print(collector.summary())  # Formatted timing report
```

## Git Worktree Workflow

**MANDATORY**: AI assistants MUST use git worktree for all development work.

### Workflow Rules

1. **Always create worktree for changes**: Before modifying code, create a worktree with a feature branch
2. **Incremental commits**: Commit changes in logical units, NOT all files at once
3. **User controls merge**: Only rebase/merge to main after explicit user confirmation
4. **Clean worktree after merge**: Remove worktree directory after successful merge

### Commands Reference

```bash
# Create worktree with new branch
git worktree add ../brain-parcellation-<feature> -b <feature-branch>

# Example: Adding pytorch backend
git worktree add ../brain-parcellation-pytorch-backend -b feature/pytorch-backend

# List all worktrees
git worktree list

# Work in worktree directory
cd ../brain-parcellation-<feature>

# Incremental commits (DO NOT use git add . && git commit)
git add src/module/schema.py
git commit -m "Add data schema for feature X"

git add src/module/pipeline.py
git commit -m "Implement pipeline logic for feature X"

git add tests/test_module.py
git commit -m "Add unit tests for feature X"

# When user confirms merge
git checkout master
git merge <feature-branch>  # or: git rebase master <feature-branch>

# Clean up after merge
git worktree remove ../brain-parcellation-<feature>
git branch -d <feature-branch>
```

### Commit Guidelines

| Change Type | Commit Separately |
|-------------|-------------------|
| Schema/dataclass changes | Yes - commit first |
| Core logic implementation | Yes - one commit per function/class |
| Tests | Yes - separate from implementation |
| Config changes | Yes - document what changed |
| Documentation | Yes - separate commit |

### Branch Naming Convention

```
feature/<description>     # New features
fix/<issue-description>   # Bug fixes
refactor/<component>      # Code refactoring
docs/<topic>              # Documentation updates
```

### AI Assistant Rules

1. **NEVER commit directly to master** - Always use worktree + feature branch
2. **NEVER squash all changes into one commit** - Preserve change history
3. **ALWAYS ask user before merge/rebase** - User decides when to integrate
4. **ALWAYS clean up worktree after merge** - Keep repository tidy

## Code Conventions

- **Functions < 30 lines**: Following Linus's principle "short and sweet"
- **Data structures first**: Immutable dataclasses define all data flow
- **Hemisphere-aware**: All operations handle left/right separately
- **Lazy imports**: TensorFlow/PyTorch imported inside functions to delay GPU initialization
- **Config via YAML**: Label mappings and parameters in `config.yaml` files

## Quality Assurance

After modifying any module, run the following QA commands:

```bash
# Lint check and auto-fix
uvx ruff check <module> --fix

# Format code
uvx ruff format <module>

# Type check
uvx ty check <module>
```

## Linus Torvalds Philosophy (架構設計 / 重構 / Review)

> "Bad programmers worry about the code. Good programmers worry about data structures and their relationships."

Reference: `.claude/philosophy_guide/linus_torvalds_philosophy_guide.md`

### Architecture Design (設計架構)

**Before writing code, answer these questions:**

| Checklist | Question |
|-----------|----------|
| 資料結構 | 資料結構設計好了嗎？程式碼圍繞資料組織嗎？ |
| 簡單性 | 這是解決問題的最簡單方式嗎？ |
| 實際問題 | 是在解決實際問題還是假想問題？ |
| 演化 | 從小開始，讓系統在使用中成長 |

**Core principles:**
- **資料結構優先**: 先設計資料結構，程式碼自然變簡單
- **實用主義**: 理論 vs 實踐衝突時，實踐永遠贏
- **不要過度設計**: 不要為假想的未來需求添加抽象層
- **從小開始**: 讓專案在使用中演化，過早抽象化是危險的

### Code Refactoring (程式重構)

**Good Taste = 消除特殊情況**

```python
# Bad: 特殊情況處理
if is_first_element:
    handle_first()
else:
    handle_normal()

# Good: 重寫讓特殊情況消失
for item in unified_iterator():
    handle(item)
```

**Refactoring checklist:**
- [ ] 有沒有可以消除的 if/else 特殊情況？
- [ ] 縮排超過 3 層？→ 拆分函數
- [ ] 函數超過 24 行？→ 拆分函數
- [ ] 用不同角度看問題，能否更優雅？

### Code Review Guidelines (程式碼審查)

**Review checklist:**

| Category | Check |
|----------|-------|
| 資料結構 | 資料設計正確嗎？複雜程式碼是否源於錯誤資料設計？ |
| 品味 | 有無可消除的特殊情況？縮排 ≤3 層？函數 ≤24 行？ |
| 可讀性 | 區域變數短、全域變數描述性？需要很多註解嗎？ |
| 清晰度 | 隨機程式設計師能立即看懂嗎？有「聰明」技巧嗎？ |

**Anti-patterns to reject:**
- 🚫 光說不練 (討論設計但不寫 patch)
- 🚫 過度設計 (為假想需求添加抽象)
- 🚫 犧牲可讀性 (炫技、長函數、深巢狀)
- 🚫 忽視資料結構 (先寫程式碼再考慮資料)

### Naming Convention (命名慣例)

```python
# Local variables: 短 (作用範圍有限)
i, j, p, tmp, arr

# Global functions: 描述性
count_active_users()
compute_distance_map()

# NO CamelCase, NO Hungarian notation
# YES snake_case for Python
```

### Comment Philosophy (註解哲學)

```python
# Bad: 說明「是什麼」
# Increment counter by 1
counter += 1

# Good: 說明「為什麼」
# Skip first element to avoid double-counting header
for item in data[1:]:
    process(item)
```

> "If you write code that needs comments at the end of a line, your code is crap."

## Dependencies

**Core**: nibabel, numpy, scipy (distance transforms), pydantic, PyYAML
**ML**: tensorflow, torch (backend-dependent, selected via `--backend` flag)
**GPU**: pynvml (GPU monitoring)
**Segmentation**: Internal `src/SynthSeg/` module with multi-backend support

## Output Files

```
<input>_resample.nii.gz    # Resampled to 1mm isotropic
<input>_synthseg.nii.gz    # Full parcellation
<input>_synthseg5.nii.gz   # 5-class tissue segmentation
<input>_synthseg33.nii.gz  # 33-class brain structures
<input>_david.nii.gz       # White matter parcellation
<input>_WMH_PVS.nii.gz     # WMH mask (if enabled)
<input>_DWI.nii.gz         # DWI mask (if enabled)
<input>_CMB.nii.gz         # CMB mask (if enabled)
original_*.nii.gz          # All outputs restored to original dimensions
```