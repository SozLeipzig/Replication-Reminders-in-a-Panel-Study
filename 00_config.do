
*****************************
** NEPS B155: Partner CAWI **
*****************************

* Date: 		7 December 2025
* Data version: NEPS Starting Cohort 1 (Newborns) 11-0-0

clear all
version 		18.0
set more 		off
clear matrix
clear mata
set maxvar  	120000


*************** Globals  - to be specified 
global 			dir    "...\SC1\SC1_O_11-0-0\Stata14"            // Original data
global 			para   "...\03_konsortialdaten\HE\B_155\Stata14" // Para data 
global 			work   "...\20240920_SUF"                        // Working directory
global 			data   "...\20240920_SUF\data"                   // Edited data
global 			output "...\20240920_SUF\output"                 // Graphs/Tables/...

/*************** Do-Files
doedit			"${work}\01_primary_partner-cawi.do"
doedit			"${work}\02_preparation_partner-cawi.do"
doedit			"${work}\03_descriptives.do"
doedit			"${work}\04_event_history_analysis.do"
doedit			"${work}\05_analysis_on_item_non-response.do" */

