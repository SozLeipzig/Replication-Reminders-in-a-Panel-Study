******************************
** Descriptives B155 - CAWI **
******************************

use 			"$work/data_02_preparation.dta", clear

count 
tab sample, m			

tab finished tx80141, m              // n=1.529: CAWI started 687, completed 676, never started 842
tab finished tx80141 if sample==1, m // Analysis Sample n=1.525: started 687, completed	676, never started 838		
								
* Table 2: 	
foreach     	var in immigrated_partner_gen edu_partner_gen hh_median_gen p742001 conflict_mean_gen px80212_gen int_gen visit_gen {
				tab `var' if sample==1, m
				tab `var' if sample==1 & finished<., m 
									}
									
/* Some additional information on income */									
tab income              if hh_inc_bed_gen==median & sample==1, mis 
tab p741001_gen p742001 if hh_inc_bed_gen==median & sample==1, mis 
count                   if hh_inc_bed_gen==median & sample==1									
