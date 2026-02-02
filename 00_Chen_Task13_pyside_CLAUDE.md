# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Medical Image Viewer: A PySide6-based application for viewing, annotating, and analyzing medical images (DICOM/NIFTI) with segmentation mask support. The project uses a **layered architecture** (Application → Business Logic → Data) with clear separation of concerns.

**Development Status**: MVP phase (4-week timeline for core viewer + basic annotation)
**Key Technologies**: PySide6, SimpleITK, pydicom, nibabel, numpy, scikit-image

---

## Architecture Overview (Critical for Understanding)

### Three-Layer Design
1. **Application Layer**: UI (main_window, viewers, panels) - PySide6 widgets
2. **Business Logic Layer**: Managers (ImageManager, MaskManager, AnnotationManager, LabelRegistry, ToolManager)
3. **Data Layer**: Loaders (ImageLoader, MaskLoader) and data classes (ImageVolume, Mask)

**Key Design Patterns**:
- **Factory Pattern**: ImageLoader detects format (DICOM/NIFTI) and routes to appropriate loader
- **Command Pattern**: EditOperation for undo/redo via Qt's QUndoStack
- **Observer Pattern**: Qt signals for UI updates (image_loaded, mask_changed, label_updated)
- **Strategy Pattern**: Tools inherit from Tool base class (BrushTool, EraserTool, etc.)

### Critical Data Structures
```python
ImageVolume:
  - data: np.ndarray (Z, Y, X) dtype=float32
  - spacing: (z, y, x) in mm per voxel
  - origin: (x, y, z) world coordinates
  - direction: 3x3 orientation matrix
  - metadata: DICOM tags or NIFTI header

Mask:
  - data: np.ndarray (Z, Y, X) dtype=uint16 (label IDs)
  - label_map: Dict[int, LabelInfo]
  - parent_volume: reference ImageVolume (for spatial validation)

EditOperation:
  - slice_index, axis, mask (binary), old_values, new_values, label_id
  - Managed by QUndoStack for undo/redo
```

### Performance Considerations
- **RenderCache**: LRU cache of 50 rendered slices (~200MB for 512×512)
- **Lazy Loading**: Slices loaded on-demand for large volumes (future optimization)
- **Window/Level**: Applied during rendering, not stored in data
- **Target**: Load 512³ CT < 2s, render > 30 FPS, brush < 16ms per frame

---

## Code Quality Philosophy: Linus Torvalds' Principles

This project follows Linus Torvalds' proven philosophy for building high-quality, maintainable software. Apply these principles to every decision.

### 1. "Good Taste" - The First Principle

> "Sometimes you can see a problem from a different angle, rewrite it, and the special cases disappear, becoming the normal case."

**What it means**: Good taste is intuition built from experience. The best code eliminates edge cases naturally through better design.

**Applied to this project**:
- **Data structures first**: Before writing any tool or feature, ask "Can I redesign the data to make the code simpler?"
  - Example: EditOperation design eliminates need for separate undo/redo classes by using reversible operations
- **Eliminate conditional branches**: If you find yourself writing `if/else` to handle special cases, the design is wrong
  - ImageLoader's factory pattern eliminates format-checking conditionals throughout the codebase
- **One design path, not many**: Rather than adding more options, redesign to make one path work for all cases

### 2. "Never Break Userspace" - The Iron Rule

> "We do not break userspace!"

**What it means**: Any change that causes existing functionality to fail is a bug, no matter how "theoretically correct" it is.

**Applied to this project**:
- **Mask format stability**: Once users create masks in NIFTI format, the loader must always read them correctly
- **API contracts**: Manager methods like `ImageManager.load_image()` cannot change behavior without notice
- **Backward compatibility**: Phase upgrades must not break existing projects or annotations
- **Database migrations**: If config format changes, old configs must still load correctly

**When adding features**:
- Ask: "Will an existing user's workflow break with this change?"
- If yes, you must support both old and new formats
- Never silently convert without permission

### 3. Pragmatism Over Perfectionism - The Creed

> "I'm a pragmatic bastard."

**What it means**: Solve real problems that users have, not imaginary threats. Reject "theoretically perfect" solutions that add unnecessary complexity.

**Applied to this project**:
- **MVP-first approach**: Don't build Phase 9 features in Week 1
- **Real vs theoretical problems**:
  - Real: "Users can't load their DICOM series" → solve immediately
  - Theoretical: "What if someone modifies mask data directly?" → solve when it happens
- **Complexity must earn its keep**: Every abstraction, every pattern, every feature must solve a real user problem
  - If only Phase 7 needs DICOM-SEG support, don't complicate the loader now
  - Add it when needed, in Phase 7

**Anti-pattern to avoid**:
- Building a "perfect" plugin architecture for future image formats
- Adding options and configuration knobs "for flexibility"
- Complex inheritance hierarchies for code reuse

### 4. Obsession with Simplicity - The Standard

> "If you need more than 3 levels of indentation, you're screwed anyway, and should fix your program."

**What it means**: Code complexity is the root of all evil. Simple code is easier to debug, modify, test, and maintain.

**Applied to this project**:
- **Function size limit**: If a function needs explanation, it's too long. Break it down
  - `ImageLoader.load()` is straightforward: detect format, dispatch to loader, return volume
  - Each sub-loader handles its own complexity
- **Indentation rule**: Max 2-3 levels. If you find yourself 4 levels deep, flatten it
  ```python
  # Bad: too many nested conditions
  if volume is not None:
      if mask is not None:
          if mask.data.shape == volume.shape:
              renderer.set_mask(mask)

  # Good: fail early, reduce nesting
  if volume is None or mask is None:
      return
  if mask.data.shape != volume.shape:
      raise AlignmentError()
  renderer.set_mask(mask)
  ```
- **Naming conventions**: C-style simplicity (Linus philosophy)
  - Not: `create_and_initialize_segmentation_mask_with_validation`
  - Yes: `create_mask(volume)` — obvious what it does
- **No magic**: Code must be obvious to someone reading it cold
  - No clever bit manipulation if addition works
  - No metaclasses if inheritance works
  - No decorators if a function call works

---

### Five-Layer Analysis: How to Think About Every Problem

When adding a feature or fixing a bug, follow this framework:

#### Layer 1: Data Structure Analysis
> "Bad programmers worry about the code. Good programmers worry about data structures."

**Ask yourself**:
- What is the essential data? Can it be represented more simply?
- Where does data flow? Who owns it? Who modifies it?
- Is there unnecessary data copying or transformation? (ImageVolume stores data once; SliceRenderer doesn't copy)
- Can you eliminate a whole class of bugs by restructuring the data?

**Example from this project**:
- EditOperation as a reversible command eliminates need for separate undo/redo stacks
- Label metadata embedded in Mask.label_map eliminates need for separate label storage
- Use uint16 for mask data (not float) eliminates rounding artifacts

#### Layer 2: Edge Case Identification
> "Good code has no special cases."

**Ask yourself**:
- Count your if/else branches. Is each one essential business logic, or a patch for poor design?
- Can you redesign the data to eliminate these branches?
- Does every test case need its own condition, or is one code path sufficient?

**Example from this project**:
- Rather than checking "is mask aligned?" in 10 places, validate once at load time
- Rather than special-casing different DICOM orientations, use the direction matrix consistently
- Rather than different undo/redo logic for different tools, one EditOperation handles all

#### Layer 3: Complexity Review
> "The essence of any feature can be explained in one sentence."

**Ask yourself**:
- What is the core purpose? (One sentence)
- How many concepts does the implementation use?
- Can you cut that number in half? And then in half again?
- Is there a dumber, clearer way?

**Example**:
- Feature: "Let users paint and erase segmentation masks"
- Dumb version: Click tool → generate EditOperation → apply to Mask → re-render (3 concepts: Tool, EditOperation, Renderer)
- Not dumb version: Builder patterns, state machines, layer management, etc. (10 concepts)

#### Layer 4: Destructive Analysis
> "What can break? And how do we not break it?"

**Ask yourself**:
- List every existing feature that could be affected by this change
- Which dependencies will be broken?
- How can we improve things without breaking anything?
- What's our escape hatch if something goes wrong?

**Example for Phase 7 (DICOM-SEG)**:
- Existing: Users have NIFTI masks
- Breaking change: Loading DICOM-SEG in a way that breaks NIFTI loading
- Solution: Add DICOM-SEG loader without touching NIFTI loader
- Escape hatch: If DICOM-SEG is buggy, users can still use NIFTI

#### Layer 5: Practicality Validation
> "Theory and practice sometimes clash. Theory loses. Every single time."

**Ask yourself**:
- Does this problem actually exist in production? Or is it theoretical?
- How many users are genuinely affected?
- Does the solution's complexity match the problem's severity?
- Is there a 80% solution that solves 100% of real cases?

**Examples**:
- Complexity: Full VTK 3D rendering (2 weeks, ~2000 LOC)
  Problem: "Users want to see 3D?" (maybe 1 person asked)
  Judgment: ❌ Not worth doing yet. Phase 9 is correct.

- Complexity: Crash recovery (~100 LOC)
  Problem: "Users lose work if app crashes" (real, frequent)
  Judgment: ✅ Worth doing. Phase 4.

---

### Decision Output Framework

When faced with any architectural decision, decision point, or code review:

#### 【Core Judgment】
```
✅ Worth Doing: [Specific reason using Linus's framework]
❌ Not Worth Doing: [What's the real problem to solve instead?]
```

#### 【Key Insights】
```
Data Structure: [The critical relationship you discovered]
Complexity: [The unnecessary complexity you can eliminate]
Risk Point: [Where the biggest breakage could occur]
```

#### 【Linus-Style Solution】
```
Step 1: Simplify the data structure
Step 2: Eliminate all special cases
Step 3: Implement the dumbest, clearest version
Step 4: Verify zero breakage
```

---

### Code Review: Three-Tier Judgment

When reviewing code, immediately evaluate:

#### 【Taste Rating】
- 🟢 **Good Taste**: Data-driven design, no special cases, simple
- 🟡 **Mediocre**: Works, but has unnecessary complexity or edge cases
- 🔴 **Garbage**: Multiple layers of indentation, special-case handling, "clever" code

#### 【Fatal Flaw】
- Point out the worst technical issue first
- Ignore coding style (that's what black/ruff is for)
- Focus on: data structure, edge cases, complexity

#### 【Direction for Improvement】
```
"These 10 lines have 3 special cases. Redesign so there's one path."
"The data structure is wrong. It should be..."
"This function is doing 3 things. Split it into 3."
```

---

### Red Flags: When to Reject a Design

🚩 **Multiple special-case handlers**: One if/else is business logic. Three is design failure.
🚩 **Functions over 50 lines**: Either it's doing multiple things (split it) or you're missing an abstraction (find it).
🚩 **Inheritance for code reuse**: Use composition instead. Only inherit for polymorphism.
🚩 **Configuration options for every scenario**: Design so one path handles all cases.
🚩 **"Theoretical perfection"**: If it solves a non-existent problem, don't build it.
🚩 **Breaking existing behavior**: No matter how elegant the change, don't do it.

---

---

## Modern Python Toolchain: Python 3.11 + uv + ruff + pyright

This project uses cutting-edge Python development tools optimized for **speed, reliability, and simplicity** (following Linus's pragmatism).

### Why These Tools?

| Problem | Traditional | Solution | Benefit |
|---------|-----------|----------|---------|
| **Slow package install** | pip (30-45s) | **uv** | 10-100x faster (3-5s) |
| **Slow linting** | black + pylint + isort (30s+) | **ruff** | 10-100x faster (0.3s) |
| **Type checking lag** | mypy (8-10s) | **pyright** | 2-3x faster + Qt support |
| **Total workflow** | 70+ seconds | **Combined tools** | < 8 seconds ✅ |

### Python 3.11 Advantages for Medical Imaging

- **10-60% faster**: Optimized numeric operations (numpy/medical imaging core)
- **Better type hints**: `TypeVarTuple`, `Self`, exception groups for error handling
- **Exception groups**: Useful for multi-stage image processing pipelines
- **Performance**: Specifically optimized for array operations (medical imaging core)

### Tool Configuration

#### 1. **uv** - Ultra-Fast Package Manager

```bash
# Install uv (one-time)
curl -LsSf https://astral.sh/uv/install.sh | sh

# Use uv instead of pip for all operations
uv sync                 # Install all deps (3-5s vs 45s with pip)
uv run pytest          # Run tests with installed environment
uv run ruff check      # Run linting
uv add numpy==2.0.0    # Add new dependency and sync
```

**Why uv over pip/poetry?**
- Native lockfile support (uv.lock - reproducible builds)
- Virtual environment management built-in
- Compatible with pyproject.toml standard
- Active development by Astral (ruff team)

#### 2. **ruff** - Lightning-Fast Linting + Formatting

Replaces: black + pylint + flake8 + isort + isort

```bash
# One tool for everything
uv run ruff check src/          # Find issues
uv run ruff check --fix src/    # Auto-fix
uv run ruff format src/         # Format code

# Configuration in pyproject.toml
[tool.ruff]
line-length = 100
target-version = "py311"
select = ["E", "F", "W", "I", "N", "UP", "B"]  # Enforce simplicity

[tool.ruff.per-file-ignores]
"tests/*" = ["F401", "F841"]  # Unused imports ok in tests
```

**Performance**: 28x faster than traditional tools (8.5s → 0.3s)

#### 3. **pyright** - Type Checking for Medical Code

```bash
# Type check (2-3s vs 8-10s with mypy)
uv run pyright

# Configuration in pyproject.toml
[tool.pyright]
include = ["src"]
typeCheckingMode = "strict"
reportMissingTypeStubs = false  # Medical imaging libraries lack stubs
reportUnusedVariable = "warning"
pythonVersion = "3.11"
```

**Why pyright over mypy?**
- 2-3x faster
- Excellent PySide6/Qt support (crucial for this project)
- Better NumPy type handling
- Used by VS Code Pylance (IDE integration)

#### 4. **pytest** - Testing with Parallel Execution

```bash
# Run tests with parallelization (auto)
uv run pytest                           # Auto-parallel (depends on CPU cores)
uv run pytest tests/unit/               # Unit tests only
uv run pytest --cov=src --cov-report=html  # Coverage report

# Configuration in pyproject.toml
[tool.pytest.ini_options]
testpaths = ["tests"]
python_files = ["test_*.py"]
addopts = "-n auto --strict-markers"  # Parallel by default
markers = ["unit", "integration", "slow"]

[tool.coverage.run]
source = ["src"]
branch = true
```

### Complete Development Workflow (One Command)

```bash
# Bootstrap project (first time only)
python scripts/bootstrap.py

# Daily development
just dev                 # Start application
just test               # Run all tests
just lint               # Check code quality
just check              # All quality checks (lint + type + test)
just clean              # Clean build artifacts
```

### Pre-commit Hooks (Fail-Fast Quality)

```bash
# Install hooks (automatic)
uv run pre-commit install

# Runs automatically on every commit:
# 1. ruff lint (fail if issues)
# 2. pyright type check (fail if type errors)
# 3. pytest unit tests (fail if tests break)
# Total time: < 2 seconds
```

Configuration (`.pre-commit-config.yaml`):
```yaml
repos:
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.2.0
    hooks:
      - id: ruff
        args: [--fix]
      - id: ruff-format

  - repo: https://github.com/RoelAdriaans/pre-commit-pyright
    rev: 1.1.347
    hooks:
      - id: pyright
        args: [--level=error]
```

---

## Performance Engineering Strategy

Medical imaging demands rigorous performance monitoring. This project includes **production-ready profiling infrastructure** from day one.

### Performance Targets (MVP)

| Operation | Target | Rationale |
|-----------|--------|-----------|
| **Load 512³ CT** | < 2s | User expectation: instant response |
| **Render slice** | < 33ms (30 FPS) | Smooth navigation |
| **Brush stroke** | < 16ms (60 FPS) | Responsive annotation |
| **Undo/redo** | < 100ms | Instant feedback |
| **Memory (512³)** | < 2GB | Typical workstation RAM |

### Profiling Infrastructure

```python
# Enable profiling in development
from src.core.profiling.profiler import enable_profiling, get_profiler

enable_profiling(memory_tracking=True)
profiler = get_profiler()

# Measure any operation
with profiler.measure("operation_name"):
    load_dicom_file(path)

# Get results
summary = profiler.get_summary()
for op_name, stats in summary.items():
    print(f"{op_name}: {stats['avg_ms']:.1f}ms avg")
```

### One-Command Profiling

```bash
# Profile specific operations
python scripts/profile.py load-dicom tests/performance/test_data/synthetic_dicom_medium/
python scripts/profile.py render-slice --volume-size 512
python scripts/profile.py brush-stroke --iterations 100

# Generate flamegraph (install py-spy first)
python scripts/profile.py load-dicom <path> --flamegraph
```

### Benchmark Suite

```bash
# Generate synthetic test data (various sizes)
python tests/performance/generate_test_data.py

# Run benchmark suite
uv run pytest tests/performance/benchmarks/ --benchmark-only

# Compare with baseline
uv run pytest tests/performance/benchmarks/ \
  --benchmark-compare=0001 \
  --benchmark-compare-fail=mean:10%
```

### Memory Profiling

```bash
# Line-by-line memory tracking
uv run python -m memory_profiler scripts/profile.py load-dicom <path>

# Memory timeline visualization
python scripts/profile_memory.py
```

### CI/CD Performance Monitoring

GitHub Actions automatically:
1. Runs benchmark suite on every PR
2. Compares with baseline
3. Fails if performance regresses > 10%
4. Comments PR with results table

---

## CI/CD Pipeline Architecture

### GitHub Actions Workflow

Stages (total: ~5 minutes):
```
Lint (30s) → TypeCheck (45s) → Test (2-3m) → Build (1m) → Deploy Docs
```

**Fail-fast principle**: Stop immediately on first failure

### Quality Gates

| Gate | Tool | Status | Threshold |
|------|------|--------|-----------|
| **Lint** | ruff | 🟢 Zero errors | Required |
| **Type** | pyright | 🟢 Zero errors | Required |
| **Test** | pytest | 🟢 All pass | Required |
| **Coverage** | pytest-cov | 🟢 ≥70% | Warning at 60% |
| **Performance** | pytest-benchmark | 🟢 < 10% regression | Warning |

---

## Common Commands

### Setup & Installation
```bash
# Create virtual environment
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Install development dependencies
pip install -r requirements-dev.txt

# Install in editable mode (for active development)
pip install -e .
```

### Running the Application
```bash
# Run application
python src/main.py

# Run with debug logging
export MV_DEBUG=1 && python src/main.py
```

### Testing
```bash
# Run all tests
pytest tests/ -v

# Run with coverage report
pytest tests/ --cov=src --cov-report=html

# Run specific test file
pytest tests/test_image_loader.py -v

# Run specific test
pytest tests/test_image_loader.py::test_load_nifti -v

# Run tests matching pattern
pytest tests/ -k "load" -v

# Run with detailed output
pytest tests/ -vv --tb=short
```

### Code Quality
```bash
# Format code (auto-fix)
black src/ tests/

# Check formatting
black --check src/

# Lint code
ruff check src/

# Fix linting issues
ruff check --fix src/

# Type checking
mypy src/

# All quality checks combined
black src/ && ruff check --fix src/ && mypy src/
```

### Build & Documentation
```bash
# Generate API documentation (future)
sphinx-build -b html docs/ docs/_build/

# Build application package
python -m build

# Check package before distribution
twine check dist/*
```

### Git Workflow
```bash
# Check status
git status

# View changes before commit
git diff

# Create feature branch
git checkout -b feature/description

# Stage and commit
git add .
git commit -m "type(scope): description"

# Example commits:
# feat(image-loader): add DICOM-SEG support
# fix(brush-tool): correct pixel coordinate transform
# test(mask-ops): add undo/redo tests
# refactor(core): extract geometry utilities
# docs(readme): update installation instructions
```

---

## Key Module Responsibilities

### `src/core/`
- **image_volume.py**: ImageVolume dataclass with coordinate transformations
- **image_loader.py**: Factory + format detection (DICOM → SimpleITK, NIFTI → nibabel)
- **mask_loader.py**: Mask I/O (NIFTI only for MVP, DICOM-SEG in Phase 7)
- **segmentation_manager.py**: Mask operations, label management
- **exceptions.py**: Custom exception hierarchy (MedicalImageError, etc.)

### `src/ui/`
- **main_window.py**: Application entry point, menu bar, toolbar, dock widgets
- **image_viewer.py**: QGraphicsView-based slice display with zoom/pan
- **label_panel.py**: Label list, visibility toggle, color picker
- **settings_panel.py**: Window/level sliders, zoom controls, navigation
- **dialogs/**: File open/save dialogs, settings

### `src/rendering/`
- **slice_renderer.py**: Renders ImageVolume + Mask overlay to QPixmap (window/level applied here)
- **render_cache.py**: LRU cache for rendered slices, invalidation on edits

### `src/tools/`
- **base_tool.py**: Abstract Tool class (on_press, on_move, on_release)
- **brush_tool.py**: Freehand painting with configurable radius
- **eraser_tool.py**: Removes labels (sets pixels to 0)
- **fill_tool.py**: Flood fill (Phase 5)

### `src/managers/`
- **image_manager.py**: Load/unload images, current image tracking
- **mask_manager.py**: Create/load/save masks, alignment validation
- **annotation_manager.py**: EditOperation application, QUndoStack management
- **tool_manager.py**: Tool registration and activation
- **label_registry.py**: Label CRUD, statistics computation

### `src/utils/`
- **logging_config.py**: Logger setup with rotating file handler
- **geometry.py**: Coordinate transformations (world ↔ image)
- **performance.py**: Performance timing and monitoring
- **config.py**: Configuration management (~/.medical_image_viewer/config.json)

---

## When Working on Features

### Adding a New Image Format (e.g., Phase 7 DICOM-SEG)
1. Create loader class inheriting from ImageLoader in `src/core/image_loader.py`
2. Implement format detection in `ImageLoader.detect_format()`
3. Add to loader registry (auto-detected)
4. Add unit tests in `tests/test_image_loader.py`
5. Update README.md supported formats

### Adding a New Annotation Tool
1. Create Tool subclass in `src/tools/` (implement on_press, on_move, on_release)
2. Register in ToolManager in `src/main.py`
3. Add toolbar button in MainWindow
4. Add tool options widget if needed
5. Add unit tests in `tests/test_tools.py`

### Adding Manager Functionality
1. Add method to appropriate Manager (ImageManager, MaskManager, etc.)
2. Emit Qt signal for observers (e.g., `image_loaded`, `mask_changed`)
3. Connect signal to UI update in MainWindow
4. Add unit tests (use Qt's QSignalSpy for signal testing)

### Performance Issues
- Profile with `pytest --cov=src` then check coverage gaps
- Use PerformanceMonitor context manager for timing critical sections
- Check render cache efficiency with `cache.info()`
- For large volumes (>512³), check lazy_loading and mmap strategy

---

## Testing Strategy

### Test Organization
- **`tests/test_*.py`**: Unit tests for individual modules
- **`tests/integration/`**: End-to-end workflow tests
- **`tests/conftest.py`**: Shared pytest fixtures

### Fixture Examples
```python
@pytest.fixture
def sample_volume(tmp_path):
    """Create synthetic test volume"""
    import nibabel as nib
    data = np.random.rand(10, 64, 64).astype(np.float32)
    affine = np.eye(4) * np.array([1.5, 1.5, 5.0, 1.0])
    nii = nib.Nifti1Image(data, affine)
    path = tmp_path / "test.nii.gz"
    nib.save(nii, path)
    return ImageLoader.load(path)

@pytest.fixture
def qt_app():
    """Qt application fixture for UI tests"""
    app = QApplication.instance() or QApplication([])
    yield app
    app.quit()
```

### Type of Tests to Write
1. **Unit**: Single function/method with mocked dependencies
2. **Integration**: Multiple components (e.g., load image → render → overlay mask)
3. **UI**: Qt signal/slot testing with QTest and QSignalSpy
4. **Performance**: Benchmark critical paths (load time, render FPS)

---

## Coordinate Systems (Critical!)

**Three coordinate systems used throughout**:
1. **World coordinates** (x, y, z): Real-world mm, origin-based, follows DICOM
2. **Image indices** (i, j, k): Array indices (0-based), order depends on axis
3. **Screen coordinates** (px, py): Viewport pixels relative to QGraphicsView

**Convention in codebase**:
- ImageVolume stores data as (Z, Y, X) numpy array
- Spacing stored as (z, y, x) tuple
- Origin/direction follow ITK convention (x, y, z) but converted for numpy

**When transforming**:
- Use `ImageVolume.world_to_image_coords()` and `image_to_world_coords()`
- In UI: convert screen → viewport → image coords in SliceRenderer
- Always document which coordinate system is used in function signatures

---

## File I/O Patterns

### Loading DICOM Series
```python
# Auto-detects folder vs single file
volume = ImageLoader.load("/path/to/dicom/folder/")
# or
volume = ImageLoader.load("/path/to/single_file.dcm")
```

### Loading NIFTI with Mask
```python
volume = ImageLoader.load("/path/to/image.nii.gz")
mask = MaskLoader.load_nifti_mask("/path/to/mask.nii.gz", volume)

# Validate alignment
if not MaskLoader.validate_alignment(mask, volume):
    mask = MaskLoader.resample_mask(mask, volume)
```

### Saving Masks
```python
# Always save as NIFTI for MVP (DICOM-SEG in Phase 7)
MaskLoader.save_nifti_mask(mask, "/output/mask.nii.gz")

# Mask includes label metadata in NIFTI header extension
```

---

## Configuration & Environment

### Config File Location
`~/.medical_image_viewer/config.json` (auto-created on first run)

### Environment Variables (Optional)
```bash
MV_DEBUG=1              # Enable debug logging
MV_CONFIG_DIR=/path    # Custom config directory
MV_AUTO_SAVE=0         # Disable auto-save
MV_CACHE_SIZE=100      # Override render cache size
```

### Key Config Values
```python
config.get('viewer.default_window_center', 50)
config.get('viewer.default_window_width', 400)
config.get('annotation.brush_radius', 5)
config.get('performance.render_cache_size', 50)
config.get('annotation.auto_save_interval', 300)
```

---

## Dependencies and Constraints

### Core Dependencies (MVP)
- **PySide6 >= 6.6.0**: Qt 6 framework (LGPL licensed)
- **SimpleITK >= 2.3.0**: Medical imaging (DICOM series, spacing, orientation)
- **nibabel >= 5.0.0**: NIFTI I/O (gold standard for neuroimaging)
- **pydicom >= 2.4.0**: DICOM metadata extraction
- **numpy >= 1.24.0**: Array operations
- **scikit-image >= 0.21.0**: Morphological ops (brush rasterization, flood fill)

### Future Phase Dependencies
- **VTK >= 9.2.0**: 3D rendering (Phase 9)
- **pydicom-seg >= 0.4.0**: DICOM-SEG (Phase 7)
- **torch**: AI models (Phase 8+)

### Compatibility Constraints
- Python 3.10+ (type hints require 3.10)
- Windows 10+, macOS 10.13+, Linux (Ubuntu 18.04+)
- Qt 6 only (PySide6), not Qt 5
- DICOM coordinate system requires careful handling (LPS vs RAS vs custom orientation)

---

## Known Limitations & TODOs (MVP)

1. **Single orientation only**: Assumes axial view; multi-planar in Phase 6
2. **NIFTI masks only**: DICOM-SEG deferred to Phase 7 (complexity)
3. **2D rendering only**: 3D visualization in Phase 9 with VTK
4. **No lazy loading**: Entire volumes loaded in memory (future: mmap for >2GB)
5. **Linear interpolation only**: Slider-based window/level, no presets yet
6. **10 labels max**: Tested limit, can increase with UI refactoring
7. **50 undo operations**: Memory management (configurable in settings)

---

## Documentation Structure

- **README.md**: User-facing overview, quick start, features
- **docs/ARCHITECTURE.md**: System design, data flows, design patterns
- **docs/INSTALLATION.md**: Setup for all platforms, troubleshooting
- **docs/DEVELOPER_GUIDE.md**: Coding standards, testing, Git workflow
- **docs/API_REFERENCE.md**: Complete API with examples (update alongside code)
- **docs/PROJECT_PLAN.md**: 16-week timeline, phases, success criteria

**When adding features: Update API_REFERENCE.md before/after implementation**

---

## Common Pitfalls to Avoid

1. **Coordinate system confusion**: Document which system (world/image/screen) you're using
2. **Forgetting to invalidate render cache**: After mask edits, must call `renderer.invalidate_cache()`
3. **Not validating mask alignment**: Always check spacing/origin before loading external masks
4. **Skipping type hints**: All functions need hints (mypy enforced in CI)
5. **Editing without QUndoCommand**: All mask modifications must go through EditOperation + QUndoStack
6. **Assuming orientation**: DICOM images can be in any orientation (use direction matrix)
7. **Not testing edge cases**: Large volumes, corrupted files, misaligned masks must be handled

---

## Performance Profiling Quick Reference

```python
# Add to code where needed:
from src.utils.performance import PerformanceMonitor

monitor = PerformanceMonitor()

with monitor.measure('operation_name'):
    # Code to profile
    pass

print(monitor.get_report())

# Or use pytest profiling:
# pytest --profile --profile-svg tests/
```

---

## Phase Gates (For Scope Management)

- **MVP → Phase 5**: Only after all MVP tests pass + documentation complete
- **Phase 5 → Phase 6**: Advanced tools stable + no performance regression
- **Phase 6 → Phase 7**: Multi-planar views tested + DICOM-SEG format research done
- **Phase 7 → Phase 8**: DICOM-SEG compliance verified + AI requirements collected
- **Phase 9+**: VTK prototype successful, Qt integration validated

**Rule**: Don't add Phase 5+ features to MVP branch. Create separate branches per phase.

---

**Last Updated**: January 30, 2025
**For updates**: See docs/ folder and PROJECT_PLAN.md
