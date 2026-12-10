/*

Advanced Optical Microscopy Unit
Scientific and Technological Centers. Clinic Campus
University of Barcelona
C/ Casanova 143
Barcelona 08036
Tel: 34 934037159

------------------------------------------------
Gemma Martin, Maria Calvo.
------------------------------------------------
gemmamartin@ub.edu
mariacalvo@ub.edu

Name of Macro: 280_FatContentHE_v12.ijm

Date: 270525

DESCRIPTION:
This macro automatically segments and quantifies lipid droplets (LDs)
and fat cells (adipocytes) in Hematoxylin and Eosin (H&E) stained
histological images.

The segmentation is based on a previously trained Trainable Weka
Segmentation classifier, followed by morphological operations and
particle filtering according to size and circularity.

Lipid droplets and fat cells are segmented independently from the
same initial Weka segmentation mask.

INPUT:
    - Hematoxylin and Eosin stained TIFF images.
    - Weka classifier file (classifier.model).
    - Weka training data file (data.arff).

The classifier and training data must be located in a subfolder
named "model" inside the selected image folder.

OUTPUT:
    - Tab-delimited text file containing quantitative results.
    - Binary segmentation masks in TIFF format.
    - ROI sets in ZIP format for lipid droplets and fat cells.

QUANTITATIVE PARAMETERS:
    - LD Area (um2), LD Fraction (%), LD Counts, LD Average size (um2), 
    Fat Cells Area (um2), Fat Cells Fraction (%), Fat Cells Count,
    Fat Cells Average size (um2), Fat Content Area (um2), Fat Content Fraction (%),
    Fat Counts, Fat Average size (um2)

*/


// Clear all measurements
run("Clear Results");
		
// Remove all segmentation ROIs from the ROI Manager.
roiManager("reset");
		
// Close all images to reduce
run("Close All");

// ============================================================
// WELCOME MESSAGE AND USER INSTRUCTIONS
// ============================================================

// Display a brief description of the macro, input requirements
// and expected outputs before starting image processing.

showMessage("CitecUB | MOA Clinic - Image Analysis Tools",

    "<html>" +

    "<center>" +
    "<h2><font color='#458572'>" +
    "Fat Content Quantification" +
    "</font></h2>" +

    "<font color='#777777'>" +
    "280_FatContentHE_v12.ijm<br>" +
    "<i>Automated analysis of H&amp;E-stained images</i>" +
    "</font>" +
    "</center>" +

    "<hr>" +

    "<p><b><font color='#458572'>" +
    "What does this macro do?" +
    "</font></b></p>" +

    "<p>Automatically segments and quantifies lipid droplets " +
    "and adipocytes<br>in histological images using Trainable " +
    "Weka Segmentation,<br>morphological operations and " +
    "particle analysis.</p>" +

    "<p><b><font color='#458572'>" +
    "Before you start" +
    "</font></b></p>" +

    "Make sure your image folder contains:" +

    "<ul>" +
    "<li>H&amp;E-stained images in TIFF format (.tif).</li>" +
    "<li>A subfolder named <b>model</b>, containing:" +
    "<ul>" +
    "<li>classifier.model</li>" +
    "<li>data.arff</li>" +
    "</ul></li>" +
    "</ul>" +

    "This macro requires Trainable Weka Segmentation." +

    "<p><b><font color='#458572'>" +
    "What will you obtain?" +
    "</font></b></p>" +

    "<ul>" +
    "<li>Lipid droplet and fat cell segmentation.</li>" +
    "<li>Binary masks and ROI sets.</li>" +
    "<li>Total fat content estimation.</li>" +
    "<li>Area, area fraction, count and average size.</li>" +
    "</ul>" +

    "<p>All output files will be saved in a folder named " +
    "<b>Results</b><br>inside the selected image folder.</p>" +

    "<hr>" +

    "<center>" +

    "<p><b><font color='#458572'>" +
    "Ready to analyse your images?" +
    "</font></b><br>" +
    "Click OK to select your image folder.</p>" +

    "<hr>" +

    "<p><b><font color='#458572'>" +
    "Advanced Optical Microscopy Unit" +
    "</font></b><br>" +
    "CitecUB &middot; Cl&iacute;nic Campus &middot; " +
    "University of Barcelona<br>" +

    "<font color='#666666'>" +
    "gemmamartin@ub.edu | mariacalvo@ub.edu" +
    "</font></p>" +

    "<p><b><i><font color='#458572'>" +
    "Happy image analysis!" +
    "</font></i></b></p>" +

    "</center>" +
    "</html>");
		
// ============================================================
// 1. INITIALIZATION
// ============================================================

// Clear previous measurements, remove existing ROIs and close
// all open images to ensure a clean working environment.

run("Clear Results");
roiManager("reset");
run("Close All");

// ============================================================
// 2. INPUT AND OUTPUT DIRECTORIES
// ============================================================

// Ask the user to select the folder containing the input images
// and the subfolder with the Weka classifier and training data.

dir = getDirectory("Choose images folder");

// Retrieve the name of the selected folder.

pathname=File.getName(dir);

// Generate a list of all files and subfolders in the directory.

list = getFileList(dir);

// Define and create the output directory.
// All segmentation masks, ROI sets and quantitative results
// will be saved in this folder.

dirRes=dir+"Results"+File.separator;

File.makeDirectory(dirRes);

// Retrieve the total number of entries in the input directory.
// Only files with the .tif extension will be processed.

numberimages = lengthOf(list);


// ============================================================
// 3. INITIALIZATION OF RESULT ARRAYS
// ============================================================

// Create arrays to store quantitative parameters for each image.
// The index of each array corresponds to the position of the
// image in the original file list.

// Lipid droplet measurements.

LDCounts=newArray(numberimages);
LDArea=newArray(numberimages);
LDFraction=newArray(numberimages);

// Fat cell (adipocyte) measurements.

AdipocytesCounts=newArray(numberimages);
AdipocytesArea=newArray(numberimages);
AdipocytesFraction=newArray(numberimages);

// ============================================================
// 4. CREATION OF THE RESULTS FILE
// ============================================================

// Write the column headers into a tab-delimited text file.
// The file can subsequently be imported into Excel or other
// statistical analysis software.


File.append("Name Image  \t LD Area (um2) \t LD Fraction (%) \t LD Counts \t LD Average size (um2) \t Fat Cells Area (um2) \t Fat Cells Fraction (%) \t Fat Cells Count \t Fat Cells Average size (um2) \t Fat Content Area (um2) \t Fat Content Fraction (%) \t Fat Counts \t Fat Average size (um2)", dirRes+"Results.txt"); 

// ============================================================
// 5. IMAGE PROCESSING LOOP
// ============================================================

// Iterate through all entries in the selected directory.

for (i = 0; i < numberimages; i++) {
	
		// Process only TIFF files with the .tif extension.
   		// Other files and subfolders are ignored.
		if(endsWith(list[i], ".tif")) {
			
		// Open the current image.
		open(dir+list[i]);
			
		// Retrieve the original image name and remove the file
        // extension to generate the output file names.
		t=getTitle();
		shortt=substring(t, 0, lengthOf(t)-4);
			
		// Set the spatial calibration of the image.
        // One pixel corresponds to 0.586 micrometers.
        // This calibration allows particle filtering and area
        // measurements to be performed in square micrometers
        // instead of square pixels.
		run("Set Scale...", "distance=1.7065 known=1 unit=µm");
			
		// ====================================================
        // 7. TRAINABLE WEKA SEGMENTATION
        // ====================================================

        // Launch the Trainable Weka Segmentation plugin
		run("Advanced Weka Segmentation");
		wait(3000);
		
		// Load the previously saved Weka classifier.
		call("trainableSegmentation.Weka_Segmentation.loadClassifier", dir+"model\\classifier.model");
		wait(5000);
		
		 // Load the corresponding training dataset.
		call("trainableSegmentation.Weka_Segmentation.loadData", dir+"model\\data.arff");
		wait(5000);
		
		// Train the classifier using the loaded training data.
		call("trainableSegmentation.Weka_Segmentation.trainClassifier");
		wait(10000);
		
		// Generate the classified image, in which pixels are
        // assigned to the different segmentation classes.
		call("trainableSegmentation.Weka_Segmentation.getResult");
		wait(3000);
		
		// ====================================================
        // 8. GENERATION OF THE INITIAL BINARY MASK
        // ====================================================

        // Select the classification result generated by Weka.
			
		selectWindow("Classified image");	
	
		// Rename the classified image and convert it to 8-bit
        // grayscale to allow intensity-based thresholding.
	
		rename("wekamask");
		run("8-bit");
		
		// Select the Weka class represented by intensity value 85.
        // This value corresponds to the class of interest in the
        // classification model used by this macro.
      
		setThreshold(85, 85);
		
		// Set the binary background option and convert the
        // selected class into a binary segmentation mask.
        
		setOption("BlackBackground", false);
		run("Convert to Mask");
		
		// Apply a median filter with a radius of 1 pixel to
        // reduce isolated pixels and small segmentation
        // irregularities.
        
		run("Median...", "radius=1");

		// Preserve a copy of the complete initial segmentation.
        // This mask will be used independently for lipid droplet
        // segmentation and fat cell segmentation.
        
		run("Duplicate...", "title=[AllMask]");

				
		// ====================================================
        // 9. LIPID DROPLET SEGMENTATION
        // ====================================================

        // Select and duplicate the complete segmentation mask.
        // The original AllMask image remains unchanged.
				
		selectImage("AllMask");
				
		run("Duplicate...", "title=[4LDSegmentation]");
		
		// ----------------------------------------------------
        // 9.1. Preliminary particle filtering
        // ----------------------------------------------------
        // Retain potential lipid droplet candidates according
        // to their area and circularity.
        //
        // Area:        0-800 um2
        // Circularity: 0.30-1.00
        //
        // Larger objects and highly irregular structures are
        // excluded from the generated mask.
        
		run("Analyze Particles...", "size=0-800 circularity=0.30-1.00 show=Masks clear");
		
		// ----------------------------------------------------
        // 9.2. Separation of touching lipid droplets
        // ----------------------------------------------------

        // Apply Watershed segmentation to separate adjacent
        // or touching particles into individual objects.
        
		run("Watershed");
		
		// ----------------------------------------------------
		// 9.3. Final lipid droplet filtering
        // ----------------------------------------------------
        // Define the measurement parameters:
        
		run("Set Measurements...", "area shape area_fraction limit redirect=None decimal=5");
		
		// Apply more restrictive size and circularity criteria
        // to identify the final lipid droplet population.
        //
        // Area:        10-500 um2
        // Circularity: 0.70-1.00
        //
        // Generate a binary mask and add all accepted particles
        // to the ROI Manager.

		run("Analyze Particles...", "size=10-500 circularity=0.70-1.00 show=Masks clear add");		
		rename("LDs");	
		
		// ----------------------------------------------------
        // 9.4. Lipid droplet counting and data export
        // ----------------------------------------------------

        // Count the number of segmented lipid droplets by
        // retrieving the number of ROIs in the ROI Manager.
				
		LDCounts[i]=roiManager("count");
		
		// Save the individual lipid droplet ROIs.
        // These ROIs can be used for further analysis or for
        // visual validation of the segmentation.
		roiManager("save", dirRes+"ROI_"+shortt +"_LD.zip");
		
		// Save the final lipid droplet segmentation mask.
		saveAs("Tiff", dirRes+"LDmask_"+shortt +".tif");
		
		
		// ----------------------------------------------------
        // 9.5. Lipid droplet area measurements
        // ----------------------------------------------------

        // Select the foreground pixels of the binary mask.
        
		setThreshold(255, 255);
		
		// Measure the total segmented area and area fraction.
		run("Measure");
					
		// Retrieve the measurements from the first row of the
        // Results table and store them in the corresponding arrays.	
		LDArea[i]=getResult("Area", 0);			
		LDFraction[i]=getResult("%Area", 0);
										

						
		// ====================================================
        // 10. FAT CELL (ADIPOCYTE) SEGMENTATION
        // ====================================================

        // Fat cells are segmented from the original Weka mask
        // using two different size ranges.
        //
        // Different circularity criteria are applied to
        // medium-sized and large fat cells to account for
        // differences in their morphology.
        
        // ----------------------------------------------------
        // 10.1. Medium-sized fat cell segmentation
        // ----------------------------------------------------
        
		selectImage("AllMask");
		run("Duplicate...", "title=[4AdipocyteSegmentation]");

		// Apply two consecutive morphological opening operations.
        //
        // Opening consists of an erosion followed by a dilation.
        // It helps remove small structures, thin connections
        // and irregularities in the segmented regions.
        
		run("Open");
		run("Open");

		// Remove the lipid droplet ROIs from the ROI Manager
        // before starting fat cell analysis.
		roiManager("reset");
				
		// Select medium-sized fat cell candidates.
		run("Analyze Particles...", "size=501-2000 circularity=0.3-1.00 show=Masks clear");
				 
		rename("Adipocytes");	
								
		// ----------------------------------------------------
        // 10.2. Large fat cell segmentation
        // ----------------------------------------------------

        // Generate a new copy of the original Weka mask.

		selectImage("AllMask");
		run("Duplicate...", "title=[BigFatCellsSegmentation]");
		
		// Apply the same morphological opening operations.
		run("Open");
		run("Open");
		
		roiManager("reset");
				
		// Select large fat cell candidates.
		run("Analyze Particles...", "size=2001-Infinity circularity=0.0-1.00 show=Masks clear");
				 
		rename("BigFatCells");	

		// ----------------------------------------------------
        // 10.3. Combination of both fat cell populations
        // ----------------------------------------------------

        // Combine the medium-sized and large fat cell masks
        // using a logical OR operation.
        //
        // The resulting image contains the union of foreground
        // pixels from both segmentation masks.
        
		imageCalculator("OR create", "Adipocytes","BigFatCells");
		
		// Identify all connected objects in the combined mask.
        // Add the resulting objects to the ROI Manager.
        
		run("Analyze Particles...", "size=0-Infinity circularity=0.0-1.00 show=Masks clear add");
		
		// Count the total number of segmented fat cell objects.
		
		AdipocytesCounts[i]=roiManager("count");

		
		// ----------------------------------------------------
        // 10.4. Fat cell measurements and data export
        // ----------------------------------------------------

        // Perform measurements and save fat cell segmentation
        // files only if at least one fat cell has been detected.
			
		if (AdipocytesCounts[i]>0) {
			
			// Save all fat cell ROIs.
			roiManager("save", dirRes+"ROI_"+shortt +"_Fatcells.zip");
			
			// Save the combined fat cell segmentation mask.
			saveAs("Tiff", dirRes+"Fatcells_mask_"+shortt +".tif");
			
			// Select the foreground pixels and measure the
            // total segmented area and area fraction.
			setThreshold(255, 255);
			run("Measure");
												
			// Store the total fat cell area.	
			AdipocytesArea[i]=getResult("Area", 0);
			
			// Store the percentage of image area occupied
            // by the segmented fat cells.
			AdipocytesFraction[i]=getResult("%Area", 0);
			
			
			// =================================================
            // 11. TOTAL FAT CONTENT MASK
            // =================================================

            // Combine the lipid droplet and fat cell masks
            // using a logical OR operation.
            // The resulting mask represents the complete
            // segmented fat content of the image.
			imageCalculator("OR create", "Fatcells_mask_"+shortt +".tif","LDmask_"+shortt +".tif");
			
			// Save the total fat content segmentation mask
			saveAs("Tiff", dirRes+"All_mask_"+shortt +".tif");
			
		}
											
		
		 // ====================================================
        // 12. QUANTITATIVE RESULTS EXPORT
        // ====================================================

        // Append one row of measurements per processed image
        // to the tab-delimited results file.
        // All area measurements are expressed in um2.
        // Area fractions are expressed as percentages.
		
			
		File.append(t + "\t" + LDArea[i]  + "\t" + LDFraction[i] + "\t" + LDCounts[i]+ "\t" +  LDArea[i]/LDCounts[i]+ "\t" +AdipocytesArea[i] + "\t" + AdipocytesFraction[i] + "\t" + AdipocytesCounts[i]+ "\t" + AdipocytesArea[i]/AdipocytesCounts[i]+ "\t" + AdipocytesArea[i]+LDArea[i] + "\t" + AdipocytesFraction[i]+LDFraction[i] + "\t" + AdipocytesCounts[i]+LDCounts[i] + "\t" + (AdipocytesArea[i]+LDArea[i])/(AdipocytesCounts[i]+LDCounts[i]), dirRes+"Results.txt"); 
	
		// ====================================================
        // 13. CLEANUP BEFORE PROCESSING THE NEXT IMAGE
        // ====================================================

        // Clear all measurements generated during the analysis
        // of the current image.
		run("Clear Results");
		
		// Remove all segmentation ROIs from the ROI Manager.
		roiManager("reset");
		
		// Close all original and intermediate images to reduce
        // memory usage and avoid conflicts between images.
		run("Close All");
	}
		
}
	
// ============================================================
// 14. END OF MACRO
// ============================================================

// Display the final message and macro contact information.
showMessage("CitecUB | MOA Clinic",
    "<html>" +
    "<center>" +
    "<h2><font color='#458572'>Analysis completed!</font></h2>" +
    "<font color='#777777'>280_FatContentHE_v12.ijm</font>" +
    "<hr>" +
    "<p>Thank you for using our image analysis tools!</p>" +
    "<p><b><font color='#458572'>" +
    "Advanced Optical Microscopy Unit</font></b><br>" +
    "CitecUB &middot; Cl&iacute;nic Campus<br>" +
    "University of Barcelona</p>" +
    "<p><b>Questions or feedback?</b><br>" +
    "<font color='#666666'>" +
    "gemmamartin@ub.edu<br>" +
    "mariacalvo@ub.edu</font></p>" +
    "<hr>" +
    "<p><font color='#458572'><b><i>" +
    "Happy image analysis!" +
    "</i></b></font></p>" +
    "</center>" +
    "</html>");
