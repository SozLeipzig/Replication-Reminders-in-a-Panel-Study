*******************************
** Event History Analysis    ** 
** PLE and COX Regression    **
** Research Questions 1 to 3 **
*******************************

use 			"$work/data_02_preparation.dta", clear
keep  			if sample==1		

* Survival-time data settings; Event: Participation==1
stset 			tf, f(des)						
stdes
stsum

* Figure 1 
sts  			graph, title("") ///
				graphregion(fcolor(white) lcolor(white) ifcolor(white) icolor(white)) ///
				xtitle("Days since invitation was sent") ///
				ytitle("Proportion without interview") ///
				ylabel(,angle(0) labsize(small)) ///
				xlabel(, labsize(small)) /// 
				plotopts(lpattern("l") lcolor(black)) ///
				saving("${output}/ple_all", replace) 				
				
sts list
	 
* Figure 2 - Selected dates of invitations only		
sts            graph if EINL_select == 1, by(EINL_DAT) title("") ///
				legend(position(6) label (1 "10/06/22") label(2 "04/07/22") label(3 "03/08/22") ///
				label(4 "01/09/22") label(5 "26/09/22") ///
				rows(1) symxsize(*.3) si(small) ///
				subtitle("Dates of invitations:   ", position(9) size(small)) ///
				caption("Reminder was sent out:   ", size(small)))      ///
				graphregion(fcolor(white) lcolor(white) ifcolor(white) icolor(white)) ///
				xtitle("Days since invitation was sent") ///
				ytitle("Proportion without interview", margin(medsmall)) ///
				ylabel(,angle(0) labsize(small)) ///
				xlabel(, labsize(small)) ///
				saving("${output}/ple_einl_select.gph", replace) 		
	
for X in num 22806 22830 22860 22889 22914: ///
  sts list if EINL_DAT == X

				
				* Reference lines 
				gen				temp1= REMINDER1_DAT - EINL_DAT
				tab 			temp1 if EINL_DAT == 2280  & des==1 // On day 100 (...)
				tab 			temp1 if EINL_DAT == 22860 & des==1 // On day  70 (...)
				tab 			temp1 if EINL_DAT == 22889 & des==1 // On day  41 (...)
				tab 			temp1 if EINL_DAT == 22914 & des==1 // On day  16 (...)
				drop 			temp1
				sts            graph if EINL_select == 1, by(EINL_DAT) title("") ///
								xline(16 41 70 100 124 ) ///
								legend(position(6) label (1 "10/06/22") label(2 "04/07/22") label(3 "03/08/22") ///
								label(4 "01/09/22") label(5 "26/09/22") ///
								rows(1) symxsize(*.3) si(small) ///
								subtitle("Dates of invitations:   ", position(9) size(small)) ///
								caption("Reminder was sent out:   ", size(small)))      ///
								graphregion(fcolor(white) lcolor(white) ifcolor(white) icolor(white)) ///
								xtitle("Days since invitation was sent") ///
								ytitle("Proportion without interview", margin(medsmall)) ///
								ylabel(,angle(0) labsize(small)) ///
								xlabel(, labsize(small)) ///
								saving("${output}/ple_einl_select_referenceline.gph", replace) 	
							
			
/* Rate Models */
gen 			newid = _n
gen    			rmdate = REMINDER1_DAT - EINL_DAT 						     
replace 		rmdate = 999999        - EINL_DAT if REMINDER1_DAT >= . 
label 			var rmdate "Days between invitation and reminder"   	

tab 			rmdate EINL_DAT if EINL_select == 1
save 			"${work}\data_03_ratemodels.dta", replace


stset 			tf, f(des) id(newid) 				// Survival-time data settings
stsum
streg 			, dist(exp) nohr
stsplit 		reminder_sp, after(rmdate) at(0)
tab 			reminder_sp _d  if _st == 1, mis
gen 			reminder = reminder_sp >= 0 & reminder_sp < . 


eststo 		clear	

*******************
* COX REGRESSION  *
* Table 3 and     *
* Table C1 in Appendix C *
*******************

* Model 1, Table 3 - reminder + socio-demographics*
eststo: stcox ib0.reminder ib0.immigrated_partner_gen ib1.edu_partner_gen ib0.hh_median_gen ib0.u14_1 ib0.u14_3 ib0.u14_4plus, nohr efron
estimates store model1

* Model 2, Table 3 - reminder + parental conflicts + previous particiaption behavior *
eststo: stcox ib0.reminder c.conflict_gen ib0.px80212_gen ib1.int_gen ib1.visit_gen, nohr efron
estimates store model2
	 
* Model 3, Table 3 - all * 
eststo: stcox ib0.reminder ib0.immigrated_partner_gen ib1.edu_partner_gen ib0.hh_median_gen ib0.u14_1 ib0.u14_3 ib0.u14_4plus c.conflict_gen ib0.px80212_gen ib1.int_gen ib1.visit_gen, nohr efron
estimates store model3

  * Model 3 plus interaction terms, added for each indicator separately* 

  for X in any ib0.immigrated_partner_gen ib1.edu_partner_gen ib0.hh_median_gen ///
			   c.conflict_gen ib0.px80212_gen ib1.int_gen ib1.visit_gen         ///
  \   Y in num 1/3 5/8:                                                         ///
    eststo: stcox ib0.reminder##X ib0.immigrated_partner_gen ib1.edu_partner_gen ib0.hh_median_gen ib0.u14_1 ib0.u14_3 ib0.u14_4plus c.conflict_gen ib0.px80212_gen ib1.int_gen ib1.visit_gen, nohr efron  ///
  \ estimates store model3_Y

  eststo: stcox ib0.reminder##ib0.u14_1 ib0.reminder##ib0.u14_3 ib0.reminder##ib0.u14_4plus  ib0.immigrated_partner_gen ib1.edu_partner_gen ib0.hh_median_gen c.conflict_gen ib0.px80212_gen ib1.int_gen ib1.visit_gen, nohr efron
  estimates store model3_4

  * Results for Table C1 in Appendix C *
  for X in num 1/8:          ///
  lrtest model3_X model3 

* Model 4, Table 3 - includes only interaction terms for which previous LR test were stat. sign. at the 10% level * 
eststo: stcox ib0.reminder##ib0.u14_1 ib0.reminder##ib0.u14_3 ib0.reminder##ib0.u14_4plus ib0.reminder##ib1.visit_gen ib0.immigrated_partner_gen ib1.edu_partner_gen ib0.hh_median_gen c.conflict_gen ib0.px80212_gen ib1.int_gen , nohr efron
estimates store model4

esttab	model1 model2 model3 model4	 using "$output/modelle_20251207_all.csv", ///
  nobaselevels se(2) star(* 0.05 ** 0.01 *** 0.001) nogaps b(2) stats(ll N) replace 

 