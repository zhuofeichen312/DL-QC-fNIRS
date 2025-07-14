# fNIRS Data Quality Assessment Software - User Manual

## Table of Contents
- [System Requirements](#system-requirements)
- [Quick Start Guide](#quick-start-guide)
- [Main System Architecture](#main-system-architecture)
- [Module 1: Main GUI (main_gui.m)](#module-1-main-gui-maingium)
    - [Overview](#overview)
    - [Main Interface Module Sub-Architecture](#main-interface-module-sub-architecture)
    - [Load Window](#load-window)
        - [Supported Data Formats](#supported-data-formats)
        - [Data Structure Support](#data-structure-support)
    - [Main Interface Window](#main-interface-window)
        - [Data Segmentation](#data-segmentation)
        - [Preprocessing Pipeline Visualization](#preprocessing-pipeline-visualization)
            - [1. Spectral Analysis](#1-spectral-analysis)
            - [2. Wavelet Analysis](#2-wavelet-analysis)
- [Module 2: Pretrained Model GUI (Pretrained_GUI.m)](#module-2-pretrained-model-gui-pretrained_guim)
    - [Pretrained Model Application Sub-Architecture](#pretrained-model-application-sub-architecture)
    - [Features](#features)
    - [Model Selection](#model-selection)
- [Module 3: Training GUI (Training_GUI.m)](#module-3-training-gui-training_guim)
    - [New Model Training Sub-Architecture](#new-model-training-sub-architecture)
    - [Manual Quality Labeling](#manual-quality-labeling)
        - [Image Generation Sub-Process](#image-generation-sub-process)
        - [Labeling Tool Interface (label_gui_new.m)](#labeling-tool-interface-label_gui_newm)
    - [Training Configuration](#training-configuration)
    - [Output Models](#output-models)
- [Usage Workflow](#usage-workflow)
    - [Path A: Apply Pretrained Models](#path-a-apply-pretrained-models)
    - [Path B: Train Custom Models](#path-b-train-custom-models)
- [Technical Implementation](#technical-implementation)
    - [Signal Processing Pipeline](#signal-processing-pipeline)
    - [Deep Learning Pipeline](#deep-learning-pipeline)
- [Citation](#citation)
- [Support](#support)

# fNIRS Data Quality Assessment Software - User Manual

## System Requirements
- **MATLAB Version**: R2020b or later
- **Required Toolboxes**: 
  - Signal Processing Toolbox
  - Image Processing Toolbox
  - Deep Learning Toolbox
- **Hardware**: 
  - Sufficient memory (for storing local image datasets)
  - GPU (recommended for model training)

## Quick Start Guide
1. **Launch the software**: Run `main_gui.m` in MATLAB
2. **Load dataset**: Click "Load" and select your fNIRS dataset folder
3. **Choose analysis path**:
   - **Path A**: Click "Apply Pretrained Model" to use built-in pretrained models for quick assessment
   - **Path B**: Click "Train Custom Model" to develop new models using your dataset

## Main System Architecture
```mermaid
graph TD
    A[Start: main_gui.m] --> B[Load fNIRS Dataset]
    B --> C[Data Preprocessing & Visualization]
    C --> D{Choose Deep Learning Path}
    D -->|Path A| E[Apply Pretrained Model]
    D -->|Path B| F[Train New Model]
    E --> G[Pretrained_GUI Interface]
    F --> H[Training_GUI Interface]
    G --> I[Select Built-in Pretrained Model]
    G --> L[Select User-trained Model]
    I --> M[Quality Assessment Results]
    L --> M
    H --> J[Manual Data Labeling]
    J --> K[Model Training & Evaluation]
```

## Module 1: Main GUI (`main_gui.m`)

### Overview
The main interface for dataset loading, preprocessing visualization, and workflow selection.

### Main Interface Module Sub-Architecture
```mermaid
graph TD
    A["Load Window"] -- Select Sampling Rate --> B["Load Dataset"]
    B --> n2["Main Interface"]
    n2 --> n12["Display Original oxyHb"]
    n9 --> n11
    n7 --> n8 & n11
    n12 --> n13["Select Segment Count for Segmentation"]
    subgraph s1["Preprocessing Pipeline Visualization"]
        n9["Original Wavelet Transform"]
        n11["Filtered Wavelet Transform"]
        n7["Model Fitting Dialog<br/>Save Dynamic Heart Rate Results for All Subjects"]
        n8["Show Spectrum"]
    end
    n13 -- Optional Operation for Pipeline Demonstration --> n7
    n13 --> C{"Choose Deep Learning Path"} -- Option A --> D["Pretrained Model Button"]
    C -- Option B --> E["Train New Model Button"]
```

### Load Window

#### Supported Data Formats
- **Homer2 .nirs files**: Standard fNIRS format
- **MATLAB .mat files**: Must contain `d`, `SD` fields; optional `s`, `t`, `age` (age for DPF calculation)

#### Data Structure Support
1. **Subfolder Structure**: `DatasetFolder/Subject1/data.nirs`
2. **Direct File Structure**: `DatasetFolder/Subject1.nirs`

### Main Interface Window

#### Data Segmentation
- **Function**: Divide continuous signals into analysis segments
- **Purpose**: Prepare data for preprocessing and subsequent deep learning quality assessment

#### Preprocessing Pipeline Visualization
This section is optional and used to demonstrate the preprocessing pipeline on a single subject

##### 1. Spectral Analysis
- **Purpose**: Heartbeat frequency range detection for filtering
- **Method**: Power spectral density analysis with Gaussian fitting
- **Output**: Optimal heartbeat frequency bounds for each subject
- **Visualization**: Spectrum plot with fitted heartbeat range shown as shaded area

##### 2. Wavelet Analysis
- **Original CWT**: Continuous wavelet transform of raw signals
- **Filtered CWT**: Heartbeat-filtered wavelet coefficients
- **Visualization**: Time-frequency plots comparing before and after filtering

## Module 2: Pretrained Model GUI (`Pretrained_GUI.m`)

### Pretrained Model Application Sub-Architecture
```mermaid
graph TD
    A[Start Pretrained GUI] --> B{Test Dataset Prepared?}
    B -->|No| C[Preprocessing Pipeline]
    B -->|Yes| D[Skip to Model Selection]
    C --> G[Save Test Dataset]
    G --> D
    D --> I[Select Pretrained Model]
    I -->|Built-in Model| J[Load Default Model]
    I -->|User Model| K[Load User-trained Model]
    J --> L[Apply Model to Test Dataset]
    K --> L
    L --> M[Generate Quality Predictions]
    M --> N[Save Results & Statistics]
```

### Features
- **Automatic Dataset Preparation**: Preprocessing pipeline from raw data if dataset doesn't exist
- **Multiple Model Support**: SqueezeNet, GoogleNet, ResNet50, EfficientNetB0
- **Custom Model Loading**: Support for user-trained models (.mat format)
- **Batch Processing**: Automated quality assessment for entire datasets
- **Results Export**: Generate .mat files with per-segment quality predictions

### Model Selection
- **Built-in Models**: Models pre-trained on large fNIRS datasets
- **Custom Models**: Place .mat files containing user-trained models in respective model subfolders

## Module 3: Training GUI (`Training_GUI.m`)

### New Model Training Sub-Architecture
```mermaid
graph TD 
    E[Start Train New Model Interface] --> n18["Manual Data Labeling"]
    n18 -- Preprocessing --> n19["Prepare Images for Labeling"]
    n19 --> n20["Open Labeling Tool Window"]
    n18 -- Skip if Images Already Prepared --> n20
    E -- "Skip if Labeling Complete and labels.mat Exists<br/>Directly Preprocess Original Data" --> n22["Prepare Labeled Dataset<br/>Split into Train/Validation/Test"]
    n22 --> n23["Select Model Architecture and Start Training"]
    n20 -- "Generate labels.mat" --> n22
    n23 -- "Test Set Result Visualization<br/>(Ground Truth, Test Results, Method Comparison)" --> n24["Save Model and Quality Assessment Results<br/>training_results Folder"]
    n24 -- "trainedNet Model" --> n16[Can Select This Trained Model<br/>in Pretrained Model Module for New Datasets]
```

### Manual Quality Labeling

Before training can begin, data quality must be manually annotated using the integrated labeling tool.

#### Image Generation Sub-Process
When labeling is initiated, the system automatically generates standardized images if not already present:
- **Preprocessing Pipeline**: Heartbeat range detection and signal processing
- **Image Creation**: Spectrum and CWT visualizations for each segment
- **File Organization**: Systematic storage for labeling interface

#### Labeling Tool Interface (`label_gui_new.m`)

**Layout Design:**
- **Left Panel**: Status display, side-by-side Spectrum and CWT images, control buttons
- **Right Panel**: Subject/channel/segment navigation, load/save controls
- **Bottom**: Status bar with auto-save notifications

**Navigation & Controls:**
- **Sequential Navigation**: Previous/Next buttons (segment → channel → subject)
- **Direct Selection**: Channel/segment buttons or dropdowns for large datasets
- **Keyboard Shortcuts**: `←`/`→` (navigate), `G` (good), `B` (bad)
- **Status Indicators**: ○ (unlabeled), ✓ (good), ✗ (bad), △ (partial)
- **Visual Feedback**: 
  - Channel button status: completed (dark gray/light blue), incomplete (light gray), current selected (highlighted bold)
  - Segment button colors: good labels (green), bad labels (red), unlabeled (gray), current selected (highlighted bold)

**Data Management:**
- **Auto-save**: Every 30 seconds with notifications
- **Resume Capability**: Load existing labels and continue labeling

### Training Configuration
- **Model Architectures**: SqueezeNet, GoogleNet, ResNet50, EfficientNetB0
- **Training Parameters**: Optimized fixed parameters based on empirical testing
- **Data Augmentation**: Built-in image enhancement techniques

### Output Models
- **Format**: MATLAB .mat files containing trained networks
- **Reusability**: Compatible with Pretrained Model GUI for future use
- **Validation Metrics**: Accuracy, sensitivity, specificity, confusion matrices

## Usage Workflow

### Path A: Apply Pretrained Models
1. Load dataset in Main GUI
2. Set appropriate segment count
3. Launch Pretrained Model GUI
4. Wait for automatic dataset preparation (if needed)
5. Select model and apply to dataset
6. Review quality assessment results

### Path B: Train Custom Models
1. Load dataset in Main GUI
2. Set segment count for training
3. Launch Training GUI
4. Complete image generation (if needed)
5. Use labeling tool to annotate data quality (if needed)
6. Train and evaluate new model, compare with other quality assessment methods
7. Save model for future use

## Technical Implementation

### Signal Processing Pipeline
1. **Raw Data Import**: Homer2 .nirs or MATLAB .mat formats
2. **Optical Density Conversion & Concentration Calculation**: Raw intensity to optical density conversion using modified Beer-Lambert law with age-dependent DPF
3. **Heartbeat Filtering**: Spectral analysis fitting to obtain dynamic accurate heartbeat frequency ranges for different subjects
4. **Wavelet Transform**: Continuous wavelet analysis for time-frequency features using dynamic heartbeat range-guided filtering

### Deep Learning Pipeline
1. **Image Generation**: CWT image generation and standardization after dynamic heartbeat range filtering
2. **Data Labeling**: Manual binary classification (Good/Bad)
3. **Model Training**: Transfer learning with pre-trained CNNs
4. **Cross-Validation**: Subject-wise or segment-wise evaluation
5. **Quality Assessment**: Automated batch prediction on new datasets

## Citation

If you use this software in your research, please cite:

```
[Citation information to be provided by authors]
```

## Support

For technical support and questions, please refer to the documentation or contact the development team.

