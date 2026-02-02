# CLAUDE.md - rdxai Project Guide

This file provides comprehensive guidance to Claude Code when working with this medical imaging AI repository.

## Project Overview

**Purpose**: Medical imaging AI processing system for analyzing brain MRI/CT scans
**Tech Stack**: FastAPI, Advanced Alchemy (async SQLAlchemy), PostgreSQL, Redis, RabbitMQ (Funboost), TensorFlow
**Core Functionality**: DICOM processing, brain segmentation (SynthSeg), neurological condition detection (WMH, DWI, CMB, aneurysms)

## 🚨 Code Standards Priority Hierarchy

### Priority 1: Linus Code Standards (FIRST PRIORITY)
All code MUST pass "Good Taste" checks:
- ✅ Max 3 levels of indentation
- ✅ Early returns for error conditions
- ✅ Eliminate special cases → use data structures (dicts/maps)
- ✅ No if/else chains → use lookup tables
- ✅ Functions < 20 lines
- ✅ Flat logic structure

❌ **Immediate Rejection**:
- Indentation > 3 levels
- Special case handling (`if special_case:`)
- Over-abstraction (unnecessary classes/inheritance)
- Nested conditionals

### Priority 2: Layered Architecture Standards

**🔴 Core Algorithm Layer** (`code_ai/SynthSeg/`, `code_ai/pipeline/`, `code_ai/utils/inference/`)
- Linus standards + mathematical rigor
- Include complexity analysis (O(n) notation)
- Comprehensive testing and benchmarks
- Document algorithm assumptions
- **Optional**: Knuth-style detailed documentation for complex algorithms ONLY

**🟡 Business Logic Layer** (`backend/app/` routers, services, schemas)
- Linus standards + FastAPI patterns
- Async operations mandatory
- Pydantic v2 for validation
- HTTPException for errors
- Dependency injection via `Depends()`

**🟢 Data Access Layer** (`backend/app/` models, database)
- Linus standards + async database patterns
- Advanced Alchemy (async SQLAlchemy wrapper)
- PostgreSQL via asyncpg
- Transaction safety (ACID)
- Connection pool management

**🔵 Infrastructure Layer** (`code_ai/task/`, `scripts/`)
- Linus standards + functional programming
- Funboost task queue patterns
- Pure functions preferred
- High performance implementations

### Priority 3: UV Package Management (MANDATORY)
```bash
# NEVER use pip - ALWAYS use uv
uv sync              # Production only
uv sync --extra ai   # With AI dependencies
uv add <package>     # Add production dependency
uv add --dev <pkg>   # Add dev dependency
uv remove <package>  # Remove dependency
uv run <command>     # Run any command in venv
```

## Architecture Components

### 1. Backend (`backend/app/`)
FastAPI REST API server managing medical imaging workflows:
- **Entry point**: `backend/app/main.py` - uvicorn server on `APP_PORT`
- **Server setup**: `backend/app/server.py` - FastAPI app with CORS, Redis caching, lifespan management
- **Database**: Advanced Alchemy with PostgreSQL (`postgresql+asyncpg://postgres_n:postgres_p@127.0.0.1:15433/dicom`)
- **Module structure**: Each feature (study, series, sync, rerun, listen) contains:
  - `model.py` - SQLAlchemy models
  - `schemas.py` - Pydantic validation schemas
  - `service.py` - business logic
  - `routers.py` - FastAPI route handlers
  - `deps.py` - dependency injection
  - `urls.py` - URL constants

### 2. AI Processing (`code_ai/`)
Core medical imaging pipeline:
- **SynthSeg** (`code_ai/SynthSeg/`) - Brain segmentation (TensorFlow models)
- **DICOM conversion** (`code_ai/dicom2nii/`) - Format conversion using dcm2niix
- **Disease pipelines** (`code_ai/pipeline/`) - WMH, DWI, CMB, Aneurysm, Parcellation
- **Task queue** (`code_ai/task/`) - Funboost distributed processing
- **Utilities** (`code_ai/utils/`) - Resampling, inference, database ops

### 3. Task Queue (`scripts/`)
Distributed task processing (RabbitMQ via Funboost):
- **Config**: `scripts/funboost_config.py` - loads from `.env`
- **Manager**: `scripts/boosters_manager.py` - discovers and starts consumers
- **Main queues**:
  - `task_pipeline_inference_queue` - AI inference
  - `task_subprocess_queue` - subprocess commands
  - `task_dicom2nii_queue` - DICOM conversion

## Development Workflow

### Package Management (MANDATORY: uv only)
```bash
# Install dependencies
uv sync              # Production
uv sync --extra ai   # With AI extras

# Add/remove packages
uv add <package>           # Production dependency
uv add --dev <package>     # Dev dependency
uv remove <package>        # Remove dependency

# Run commands
uv run <command>           # Run in venv
```

### Infrastructure Services
```bash
# Start services (PostgreSQL, Redis, RabbitMQ)
docker-compose up -d

# Stop services
docker-compose down
```

### Run Application
```bash
# Start FastAPI backend
python backend/app/main.py
# or: uvicorn backend.app.server:app --host 0.0.0.0 --port 8000

# Start task queue workers
python scripts/boosters_manager.py
```

### Code Quality
```bash
# Format
uv run black .
uv run isort .

# Lint & type check
uv run ruff check .
uv run mypy code_ai backend

# Security scan
uv run bandit -r code_ai backend

# Test with coverage (80% minimum required)
uv run pytest
uv run pytest --cov=code_ai --cov=backend --cov-report=html
```

## Code Standards & Patterns

### Naming Conventions
- Variables/functions: `snake_case`
- Constants: `UPPER_SNAKE_CASE`
- Classes: `PascalCase` (avoid when possible - prefer functions)
- Files/directories: `lowercase_with_underscores`
- Private: `_leading_underscore`
- Use descriptive names with auxiliary verbs: `is_active`, `has_permission`

### FastAPI Patterns
```python
@router.post("/endpoint", response_model=ResponseSchema)
async def endpoint_handler(
    data: RequestSchema,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user)
) -> ResponseSchema:
    # Early return for validation
    if not data.is_valid:
        raise HTTPException(422, "Validation failed")

    # Business logic
    result = await service_function(db, data)
    return ResponseSchema.from_orm(result)
```

**Key FastAPI Requirements**:
- Use `async def` for all I/O operations
- Use `lifespan` context manager (NOT `@app.on_event`)
- Advanced Alchemy for database operations
- Pydantic v2 models for validation
- HTTPException for API errors
- Type hints on all signatures

### Error Handling
- Handle errors at function start (guard clauses)
- Use early returns for error conditions
- Place happy path last
- Use HTTPException with specific status codes
- Log errors with context

### Medical Imaging Safety

**DICOM Handling Requirements** (CRITICAL):
- ✅ ALWAYS use `.get()` for DICOM tag access (safe access pattern)
- ✅ Check for REFORMATTED sequences before processing
- ✅ Validate spatial information completeness
- ✅ Use sequence type detection before conversion
- ✅ Verify DICOM file integrity before processing

**Required Dependencies**:
- pydicom >= 2.3.0
- nibabel >= 4.0.0
- pandas >= 1.5.0
- openpyxl >= 3.1.0 (for medical reports)
- numpy, scipy, pillow
- tensorflow (for AI models)

## Medical Imaging Pipeline Flow

1. **DICOM Input** → Files received via API or filesystem
2. **Format Conversion** → dcm2niix converts DICOM to NIfTI (.nii.gz)
3. **Preprocessing** → Resample to 1mm isotropic resolution
4. **Brain Segmentation** → SynthSeg generates parcellation (33 or 5 class)
5. **White Matter Analysis** → Deep white matter parcellation (depth 4-10)
6. **Disease Detection** → Run disease models (WMH, CMB, DWI, aneurysm)
7. **Registration** → FSL FLIRT for multi-modal alignment
8. **Output** → NIfTI files and optional DICOM-SEG format

**Key Parameters**:
- `--all` - run all analyses
- `--depth_number` (default 5) - deep white matter parcellation depth
- Template-based: FSL FLIRT with `nearestneighbour` interpolation

## Important Implementation Notes

### TensorFlow GPU Configuration
All pipeline scripts must configure GPU memory growth:
```python
gpus = tf.config.experimental.list_physical_devices(device_type='GPU')
for gpu in gpus:
    tf.config.experimental.set_memory_growth(gpu, True)
```

### Task Queue Pattern
Use Funboost decorator for async tasks:
```python
@Booster(BoosterParamsMyAI(queue_name='queue_name', qps=1))
def task_function(func_params: Dict[str, any]):
    # Task implementation
    pass
```

### Medical Image File Naming
Output files follow consistent suffixes:
- `*_resample.nii.gz` - resampled to 1mm isotropic
- `*_synthseg.nii.gz` - full segmentation labels
- `*_synthseg33.nii.gz` - 33-class parcellation
- `*_synthseg5.nii.gz` - 5-class parcellation
- `*_david.nii.gz` / `*_wm.nii.gz` - white matter parcellation
- `*_WMH.nii.gz` - white matter hyperintensities
- `*_CMB.nii.gz` - cerebral microbleeds
- `*_DWI.nii.gz` - diffusion-weighted imaging abnormalities

### External Dependencies
Required external tools (must be installed):
- **FSL** (FMRIB Software Library) - image registration
- **dcm2niix** - DICOM to NIfTI conversion (must be in PATH)
- **TensorFlow models** - stored in `code_ai/resource/` (git-ignored)

## Environment Configuration

Key environment variables in `.env`:
- **Database**: `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_PORT`
- **Redis**: `REDIS_HOST`, `REDIS_PORT`, `REDIS_DB`, `REDIS_DB_FASTAPI_CACHE`
- **RabbitMQ**: `RABBITMQ_USER`, `RABBITMQ_PASS`, `RABBITMQ_HOST`, `RABBITMQ_PORT`, `RABBITMQ_VIRTUAL_HOST`
- **Application**: `APP_PORT`, `PATH_PROCESS`, `PATH_JSON`, `PATH_LOG`, `UPLOAD_DATA_API_URL`

Database connection pattern:
```python
postgresql+asyncpg://postgres_n:postgres_p@127.0.0.1:15433/dicom
```

## Testing Requirements

- Minimum 80% test coverage required
- Use pytest for all tests
- Test DICOM handling edge cases
- Mock external dependencies
- Integration tests for API endpoints
- Unit tests for pure functions

## Forbidden Operations ❌

### Absolutely Never
- ❌ `pip install` (use `uv add`)
- ❌ `pip freeze` / `requirements.txt` for new dependencies
- ❌ `conda install` for Python packages
- ❌ Deep nesting (>3 indentation levels)
- ❌ Special case handling patterns
- ❌ `@app.on_event` decorators (use `lifespan`)
- ❌ Synchronous database operations
- ❌ Direct DICOM tag access without `.get()`
- ❌ Skipping pre-commit hooks (`--no-verify`)

## Git Workflow

- Create feature branches for changes
- Run quality checks before commit
- Use descriptive commit messages
- Never skip pre-commit hooks
- Clean commit history

## Performance & Security Priorities

### Performance Critical Areas
1. **Async I/O**: All I/O operations must be async (no blocking subprocess.run())
2. **Database Connection Pool**: Properly configured pool size and timeout
3. **Caching Strategy**: Redis caching for frequently accessed data
4. **AI Model Loading**: Singleton pattern to avoid repeated model loading
5. **Batch Processing**: Optimize database insert/update operations

### Security Critical Areas
1. **Authentication**: JWT-based authentication required for all endpoints
2. **Authorization**: RBAC (Role-Based Access Control) implementation
3. **Input Validation**: Comprehensive validation for all file uploads
4. **Data Encryption**: TLS for transport, encryption at rest for sensitive data
5. **Audit Logging**: Track all data access and modifications
6. **HIPAA/GDPR Compliance**: Medical data handling requirements

## Communication Style

- Push back on unclear requirements - ask for clarification
- NEVER guess or make assumptions
- Cite sources and explain reasoning
- Be concise and technical
- Focus on practical implementation

## Additional Documentation

For detailed architecture, design patterns, and improvement roadmaps, refer to:
- `doc/README.md` - Documentation overview and navigation
- `doc/EXECUTIVE_SUMMARY.md` - High-level system assessment and improvement plans
- `doc/ARCHITECTURE_REDESIGN.md` - Comprehensive architectural analysis from DevOps, Performance, and Security perspectives
- `doc/IMPLEMENTATION_PLAN.md` - Detailed implementation plans for system improvements
- `doc/rule-conflicts-analysis.md` - Rule priority hierarchy and conflict resolution strategies
- `doc/architecture/` - Detailed architecture documentation
- `doc/api/` - API specifications
- `doc/database/` - Database design documents

**Note**: The documentation in `doc/` contains comprehensive analysis and improvement plans. When making significant architectural or design decisions, consult these documents for context and alignment with planned improvements.
