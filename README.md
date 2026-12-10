# Fat Content Quantification in H&E-Stained Images

**ImageJ/Fiji macro — 280_FatContentHE_v12.ijm**  
Version: v12 | Original macro date: 27 May 2025

Developed by: 

    Gemma Martin, PhD
    gemmamartin@ub.edu 
    Advanced Optical Microscopy Facility- CitecUB- University of Barcelona, Campus Clínic
    Adjunct Lecturer- Department of Electronic and Biomedical Engineering- Physics Faculty, University of Barcelona

    Maria Calvo, PhD
    mariacalvo@ub.edu  
    Advanced Optical Microscopy Facility- CitecUB- University of Barcelona, Campus Clínic
    Adjunct Lecturer- Biomedicine Department- School of Medicine-Campus Clínic, University of Barcelona

    Advanced Optical Microscopy Unit  
    Scientific and Technical Center (CitecUB)  
    University of Barcelona — Clínic Campus  
    C/ Casanova 143, 08036 Barcelona, Spain


## Overview

This machine learning-based ImageJ/Fiji macro was developed to automatically segment and quantify lipid droplets (LDs) and fat cells (adipocytes) in hematoxylin and eosin (H&E)-stained histological images.

The workflow combines supervised machine learning for pixel classification using Trainable Weka Segmentation with binary image processing, morphological operations and particle filtering based on area and circularity.

For each input image, the macro automatically exports quantitative measurements, binary segmentation masks and regions of interest (ROIs), facilitating subsequent quantitative analysis, visual inspection and validation of the segmentation results.

## Reproducibility statement

This repository provides version v12 of the macro used for image analysis in the associated scientific publication. Additional comments and documentation have been included to improve readability and facilitate reproducibility. The original executable code, segmentation parameters and analysis workflow have been preserved without functional modifications.

The macro is provided as a record of the original analysis workflow rather than as an updated or optimized version.

## Requirements

- [Fiji (ImageJ)](https://imagej.net/software/fiji/), with the [Trainable Weka Segmentation](https://imagej.net/plugins/tws/) plugin available.
- The original Weka classifier (`classifier.model`) and training dataset (`data.arff`). Both files are required by the original workflow.
- H&E-stained images in TIFF format with the `.tif` extension (lowercase).
- Images acquired with a spatial sampling of **0.586 µm/pixel**, corresponding to the calibration hard-coded in the macro.

The original macro uses Windows-style paths when loading the Weka files. Windows is therefore the recommended environment for reproducing the workflow without modifying the code. Compatibility with other operating systems and Fiji/plugin versions has not been verified here.

<!-- Add the original Fiji, ImageJ, Trainable Weka Segmentation and Java versions here if available. -->

## Input data and folder structure

Organize the input images and the original Weka files as follows:

```text
Input_folder/
├── image_01.tif
├── image_02.tif
├── image_03.tif
└── model/
    ├── classifier.model
    └── data.arff
```

The macro processes the `.tif` files located directly in the selected folder. It does not recursively process subfolders or files with other extensions. The `Results` subfolder is created automatically.

## How to run the macro

1. Open Fiji and save any unsaved images or measurements. The macro clears the Results table, resets the ROI Manager and closes open images at startup.
2. Open `280_FatContentHE_v12.ijm` using **Plugins > Macros > Edit...** and select the macro file.
3. Run the macro from the editor.
4. When prompted, select the input folder containing the H&E images and the `model` subfolder (not the `model` subfolder itself).
5. The macro processes each eligible image automatically. During processing, the Weka segmentation plugin and intermediate images may be displayed.
6. When processing is complete, a `Done!` message is displayed. The output files can be found in the `Results` subfolder.

Use a fresh input folder or archive any existing `Results` folder before rerunning the macro. The original code appends measurements and headers to an existing `Results.txt` file.

## Image analysis workflow

1. **Spatial calibration:** set the pixel size to 0.586 µm/pixel.
2. **Pixel classification:** load the original Weka classifier and training data, train the classifier and generate the classified image.
3. **Binary mask generation:** convert the classified image to 8-bit, select intensity value 85, convert to a binary mask and apply a median filter (radius: 1 pixel).
4. **Lipid droplet segmentation:** prefilter particles by area and circularity, apply Watershed to separate touching objects, and perform final particle filtering.
5. **Fat cell segmentation:** apply two binary opening operations to separate copies of the initial mask, filter medium-sized and large fat cell candidates independently, and combine the two masks using a logical OR operation.
6. **Total fat content:** combine the LD and fat cell masks using a logical OR operation when fat cells are detected.
7. **Data export:** save measurements, segmentation masks and ROI sets.

### Original segmentation parameters (v12)

| Segmentation step | Particle area (µm²) | Circularity | Additional processing |
| --- | ---: | ---: | --- |
| LD preliminary filtering | 0–800 | 0.30–1.00 | Before Watershed |
| LD final filtering | 10–500 | 0.70–1.00 | After Watershed |
| Medium-sized fat cells | 501–2000 | 0.30–1.00 | Two binary opening operations |
| Large fat cells | 2001–Infinity | 0.00–1.00 | Two binary opening operations |

Circularity is the ImageJ shape descriptor defined as `4π × area / perimeter²`, where a value of 1 corresponds to a perfect circle.

## Output files

All outputs are saved in the automatically generated `Results/` subfolder.

| File | Description |
| --- | --- |
| `Results.txt` | Tab-delimited quantitative results (one data row per processed image). |
| `LDmask_<image_name>.tif` | Binary mask of segmented lipid droplets. |
| `ROI_<image_name>_LD.zip` | ROI set containing detected lipid droplets, subject to successful ROI export. |
| `Fatcells_mask_<image_name>.tif` | Binary mask of segmented fat cells. |
| `ROI_<image_name>_Fatcells.zip` | ROI set containing detected fat cell objects. |
| `All_mask_<image_name>.tif` | Combined LD and fat cell segmentation mask. |

The fat cell mask, fat cell ROI set and combined mask are saved only if at least one fat cell is detected. The original code attempts to save the LD ROI set without checking whether the ROI Manager is empty.

### Quantitative measurements

The results file can be imported into Excel, R, Python or other data analysis software using tabs as the column separator.

| Output column | Intended measurement | Unit |
| --- | --- | --- |
| Name Image | Original image filename | — |
| LD Area | Total segmented lipid droplet area | µm² |
| LD Fraction | Image area fraction occupied by LDs | % |
| LD Counts | Number of detected LD objects | count |
| LD Average size | LD area divided by LD count | µm² |
| Fat Cells Area | Total segmented fat cell area | µm² |
| Fat Cells Fraction | Image area fraction occupied by fat cells | % |
| Fat Cells Count | Number of detected fat cell objects | count |
| Fat Cells Average size | Fat cell area divided by fat cell count | µm² |
| Fat Content Area | Sum of LD and fat cell areas | µm² |
| Fat Content Fraction | Sum of LD and fat cell area fractions | % |
| Fat Counts | Sum of LD and fat cell counts | count |
| Fat Average size | Sum of both areas divided by the combined count | µm² |

### Notes on interpreting the original outputs

- Area fractions are intended to be relative to the analyzed image area; the macro does not generate a separate tissue mask to exclude background outside the tissue.
- LD and fat cell segmentation is performed independently. Summed areas and fractions may double-count overlapping regions, whereas the combined OR mask represents their pixel-wise union.
- The original results-export expression does not explicitly group the additions for `Fat Content Area`, `Fat Content Fraction` and `Fat Counts`. These fields should be checked for numeric summation rather than string concatenation.
- Mean-size calculations do not include a zero-count check. Inspect results for undefined values when no objects are detected.

These notes document potential edge cases of the original implementation. No corrections have been applied to v12, and these observations do not establish whether the published dataset was affected.

## Citation

If you use this macro in your research, please cite the associated scientific publication and acknowledge the Advanced Optical Microscopy Unit (CCiTUB, University of Barcelona).

**Associated publication:** [Full publication reference and DOI to be added]

Suggested software acknowledgement:

Image analysis was performed using the Fat Content Quantification macro (280_FatContentHE_v12.ijm), developed by the Advanced Optical Microscopy Unit, CCiTUB, University of Barcelona.

## Authors and contact

Gemma Martin, PhD
gemmamartin@ub.edu 
Advanced Optical Microscopy Facility- CitecUB- University of Barcelona, Campus Clínic
Adjunct Lecturer- Department of Electronic and Biomedical Engineering- Physics Faculty, University of Barcelona

Maria Calvo, PhD
mariacalvo@ub.edu  
Advanced Optical Microscopy Facility- CitecUB- University of Barcelona, Campus Clínic
Adjunct Lecturer- Biomedicine Department- School of Medicine-Campus Clínic, University of Barcelona


