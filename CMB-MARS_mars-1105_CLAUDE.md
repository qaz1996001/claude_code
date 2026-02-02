# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**CMB-MARS** is a system for generating clinical MARS (Microbleeds on Axial-plane Resolution Scale) reports from AI-predicted cerebral microbleeds (CMB).

The system processes CMB detection results from medical MRI imaging and generates comprehensive MARS scale reports for clinical evaluation.

## Key Architecture

### Data Flow
```
Pred_CMB.json (AI predictions)
  → Data Validation & Aggregation
  → Type Classification (Infratentorial, Deep, Lobar)
  → Count Aggregation by Region
  → MARS Report Generation
  → HTML/PDF Output
```

### Core Components
1. **Input Processing**: Parse Pred_CMB.json containing AI-detected CMBs
2. **Classification Engine**: Map CMB types to anatomical regions (MARS scale)
3. **Report Generator**: Create standardized clinical reports with:
   - Total CMB counts by region and laterality
   - MARS classification scores
   - Clinical severity assessment
4. **Output Rendering**: Generate HTML/PDF reports for clinical documentation

## Data Format

### Input: Pred_CMB.json
Array of CMB detection objects. Each object contains:

**Core Fields**:
- `label#`: Unique identifier (integer)
- `class_name`: Classification status ("CMB", "Uncertain", "other")
- `type`: Type code (C1-C301) mapping to anatomical region
- `type_name`: Human-readable region name (e.g., "left insular", "right frontal")
- `pred_diameter`: Detected diameter in mm
- `CMB_prob`: Confidence score (0-1)
- `LPS_coordinates`: 3D coordinates in MRI space

**Type Code Mapping** (important for report generation):
- **Infratentorial**: C301 (brainstem), C102/C103 (cerebellum)
- **Deep**: C101-C108 (basal ganglia, thalamus, internal/external capsule, corpus callosum, DPWM)
- **Lobar**: C109-C114 (frontal, parietal, temporal, occipital, insula)

### Output: MARS Report
HTML document containing:
- Total counts by region (Infratentorial, Deep Lobar, Lobar)
- Counts by hemisphere (Right/Left)
- Severity classifications
- Clinical assessment

## Implementation Status

**Requirements**:
- Process Pred_CMB.json input
- Aggregate CMB counts by anatomical region
- Generate MARS scale classification
- Produce clinical report output (HTML/PDF)

**Technology Stack** (to be determined):
- Backend: FastAPI or pure JavaScript
- Frontend: HTML/CSS for report display
- Optional: html2canvas/jsPDF for export

## Common Development Tasks

### Report Generation Workflow
1. Load Pred_CMB.json data
2. Filter by `class_name` == "CMB" for confirmed lesions
3. Group by anatomical regions using type codes
4. Count left/right hemisphere distributions
5. Calculate MARS scores
6. Render to HTML/PDF

### Key Mapping Functions Needed
- `type → anatomical_region`: Convert C-codes to standard MARS categories
- `filter_confirmed`: Select only class_name=="CMB" items
- `aggregate_by_region`: Sum counts per region
- `calculate_mars_score`: Determine clinical severity

## Important Notes

- **Input data source**: Always process Pred_CMB.json as the source of truth
- **CMB filtering**: Only items with `class_name: "CMB"` should be counted as confirmed; "Uncertain" and "other" are handled separately
- **Laterality**: Split counts between left/right hemisphere based on type_name prefix
- **Coordinate system**: LPS coordinates are MRI-specific; store for reference but primary classification uses type codes
- **Probability scores**: CMB_prob indicates AI confidence; consider filtering threshold for clinical use
