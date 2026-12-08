**********************************
** Data preparation B155 - CAWI **
**********************************

use 		 	"${work}/data_01_primary.dta", clear
tab 			tx80142 tx80141, m 							// 4 cases did not receive a reminder, although they did not participate 
count			if tx80142==1 | (tx80142==0 & tx80141>0)  	// Analysis sample without these 4 cases
gen 			sample=1 if tx80142==1 | (tx80142==0 & tx80141>0)
recode 			sample .=0 if tx80142==0 & tx80141==0
label 			values sample lblny 
tab 			sample, m

tab 			tx80141 breakcount, m


* Start and end date CAWI
gen 			begdat_temp = word(begdat1, 1) 			
gen		 		begdat_gen = date(begdat_temp , "YMD")
format 			begdat_gen %td
label 			var begdat_gen "Start date of CAWI"
drop 			begdat_temp
format 			EINL_DAT REMINDER1_DAT 				 	
gen 			enddat_temp = word(enddat1, 1) 			
gen 			enddat_gen = date(enddat_temp , "YMD")
format 			enddat_gen %td
label 			var enddat_gen "End date of CAWI"
drop 			enddat_temp

gen 			finished=.
recode 			finished .=0 if tx80141 == 2 
recode 			finished .=1 if tx80141 == 1
label 			var finished "CAWI completed"
numlabel 		lblny, add
label  			values finished lblny
tab 			finished  tx80141, m

* Manually coding of cases that answered all substantive questions but had not clicked thorugh to the final administrative page 
* Start date and duration checked; Start date=End date 
/*... 	ID_t if c30300c<. & tx80141==2 */
replace 		enddat_gen=begdat_gen if c30300c<. & tx80141==2
replace 		finished=1 if c30300c<. & tx80141==2

* Partner's Education 
gen 			edu_partner_gen=.
recode 			edu_partner_gen .=1 if (p731852_g2_gen>=0 & p731852_g2_gen<=4)
recode 			edu_partner_gen .=2 if (p731852_g2_gen>=5 & p731852_g2_gen<=6)
recode 			edu_partner_gen .=3 if (p731852_g2_gen>=7 & p731852_g2_gen<=8)
recode 			edu_partner_gen .=4 if p731852_g2_gen==-55
label  			var edu_partner_gen "Education Partner"
label 			define lbledu 1 "Below A-level" 2 "A-level without tertiary degree" 3 "Tertiary degree" 
label 			values edu_partner_gen lbledu
tab 			p731852_g2_gen edu_partner_gen,m  

* Mother's Educatioin 
gen 			edu_p1_gen=.
recode 			edu_p1_gen .=1 if (p731802_g2_gen>=0 & p731802_g2_gen<=4)
recode 			edu_p1_gen .=2 if (p731802_g2_gen>=5 & p731802_g2_gen<=6)
recode 			edu_p1_gen .=3 if (p731802_g2_gen>=7 & p731802_g2_gen<=8)
recode 			edu_p1_gen .=4 if p731802_g2_gen==-55
label  			var edu_p1_gen "Education Anchor"
label 			values edu_p1_gen lbledu
tab 			p731802_g2_gen edu_p1_gen,m 

* Partner's nativity status
gen	 			immigrated_partner_gen=.
recode 			immigrated_partner_gen .=0 if p403000_gen==1 	// Native
recode 			immigrated_partner_gen .=1 if p403000_gen==3	// First-generation immigrant
label 			var immigrated_partner_gen "Partner immigrated"
label  			values immigrated_partner_gen lblny
tab    			immigrated_partner_gen p403000_gen, m 		

* Household Income	
gen 			tn_w11 = 1 
gen     		income = p510005 if p510005 < . 
replace 		income = .l if tn_w11 ~= 1 /* Definition of hard missings for cases, that did not participate */
sum 			income, det

gen 			inclb = income
replace 		inclb =    1 if p510007 == 1
replace 		inclb = 1000 if p510007 == 2
replace  		inclb = 1500 if p510007 == 3
replace  		inclb = 2000 if p510008 == 4 	
replace  		inclb = 2500 if p510008 == 5	
replace  		inclb = 3000 if p510008 == 6	
replace  		inclb = 4000 if p510009 == 7	
replace  		inclb = 5000 if p510009 == 8 	
replace  		inclb = 6000 if p510009 == 9 	

gen  			incub = income
replace  		incub = 1000 if p510007 == 1
replace  		incub = 1500 if p510007 == 2
replace  		incub = 2000 if p510007 == 3
replace  		incub = 2500 if p510008 == 4 	
replace  		incub = 3000 if p510008 == 5 	
replace  		incub = 4000 if p510008 == 6
replace  		incub = 5000 if p510009 == 7
replace  		incub = 6000 if p510009 == 8
replace  		incub =30000 if p510009 == 9

for X in var  	income inclb incub : gen ln_X = ln(X)

gen  			income_w10_mis = p510005_g1_L1 >=. | p510005_g1_L1 < 0
gen 			income_w10_ln = ln(p510005_g1_L1) if p510005_g1_L1 > 0 
sum 			income_w10_ln, det
replace 		income_w10_ln =r(mean) if income_w10_ln >=.

gen     		hartzIV = 0 if p731915 == 2 
replace 		hartzIV = 1 if p731915 == 1
for X in var 	p741001_gen p742001 p731111 income_w10_mis  hartzIV: /// 
tab X 
intreg 			ln_inclb ln_incub p741001_gen i.edu_p1_gen income_w10_ln income_w10_mis  hartzIV if tn_w11 == 1

* Predict continuous log income *
predict 		predinc if tn_w11 == 1, ystar(ln_inclb, ln_incub)
generate 		exp_predinc = exp(predinc)
for X in num 	7/9: tab exp_predinc p51000X , mis 

replace 		ln_income = predinc if ln_income >= . 
sum 			ln_income 

* Modified OECD Scale
gen 			hh_weight_oecd_gen=(1+0.5*(p741001_gen-p742001-1)+0.3*(p742001)) // (1+0.5*("No. of persons >14years in household" - "No. of persons <14years"-1)+0.3*"No. of persons <14years")
tab 			hh_weight_oecd_gen, m
label 			var hh_weight_oecd_gen "Modified OECD Scale - weight"
gen 			ln_oecd_gen = ln(hh_weight_oecd_gen) 
tab 			ln_oecd_gen, m

gen 			hh_inc_bed_gen=ln_income - ln_oecd_gen // as ln(a/b)=ln(a)-ln(b)
label 			var hh_inc_bed_gen "Log. household equivalence income"
sum 			hh_inc_bed_gen, d

tabstat 		hh_inc_bed_gen, stats(n mean median) // Generating dummy Var
tabstat 		hh_inc_bed_gen if sample==1, stats(n mean median) // median remains same for both groups
sum hh_inc_bed_gen if sample==1, det
generate median = r(p50)
tab income      		if hh_inc_bed_gen==median & sample==1, mis 
tab p741001_gen p742001 if hh_inc_bed_gen==median & sample==1, mis 
count 			if hh_inc_bed_gen==median & sample==1
egen 			hh_median_gen=cut(hh_inc_bed_gen) if sample ==1, group(2) 	// Reference group<Median; 1=Median or more
label  			var hh_median_gen "Household equivalence income: Median"
label  			define lblmedian 0 "Lower than median" 1 "Equal or greater than the median" 
label  			values hh_median_gen lblmedian
tab 			hh_median_gen

* Anchor's participation behaviour
gen 			int_gen=.
recode 			int_gen .=1 if tx80523_gen==11 
recode 			int_gen .=2 if tx80523_gen==10
recode 			int_gen .=3 if tx80523_gen<=9
label  			var int_gen "Anchor's participation behaviour"
label  			define lblint 1 "Always participated" 2 "Once not participated" 3 "At least twice not participated"  
label  			values int_gen lblint

* Parental conflict 
alpha 			pc03080_gen pc03090_gen pa03030_gen pa03040_gen pa03050_gen, std item detail
alpha 			pc03080_gen pc03090_gen pa03030_gen pa03040_gen pa03050_gen, item detail gen(conflict_temp)
gen 			temp=1
gen 			conflict_gen = conflict_temp - temp
drop 			conflict_temp temp
label  			var conflict_gen "Parental conflict (based on alpha)"

tabstat 		conflict_gen, stats(n mean) // Mean for Descriptives; n=1.529
tabstat 		conflict_gen if sample==1, stats(n mean) // Mean for Descriptives; n=1.525; No cases between 0.8 & 1! 

sum 			conflict_gen, meanonly
gen 			conflict_mean_gen=cond(conflict_gen <=r(mean), 0,1)
label 			var conflict_mean_gen "Parental conflict higher than mean"
label  			value conflict_mean_gen lblny
tab 			conflict_gen conflict_mean_gen

* Time to event 
egen 			last_date   =max(enddat_gen)	// 06nov2022
format 			last_date %td
gen     		tf = last_date  - EINL_DAT 		// last_date remains the same for all cases, Invitation date depends on tranche 
replace 		tf = enddat_gen - EINL_DAT if enddat_gen < .	// duration depends on tranche for invitation and date of participation
label 			var tf "Duration in days"   

* Final state
gen 			des = finished <= 1 // tx80141
label 			var des "Final state: started CAWI (incl. dropouts)"   
label  			value des lblny

* Selected Invitations
generate 		EINL_select = 1 if EINL_DAT == 22806 | EINL_DAT == 22830 | EINL_DAT == 22860 | EINL_DAT == 22889 | EINL_DAT == 22914
				// 22806 = 10.06.2022 | 22830 = 04.07.2022 | 22860 = 03.08.2022 | 22889 = 01.09.2022 | 22914 = 26.09.2022
				
* Item Non-Response
tab 			INR_gen if finished!=., m // tx80141
clonevar 		INR_sum_gen = INR_gen
recode 			INR_sum_gen 4/86=4	
recode 			INR_sum_gen 0=1 1=2 2=3 3=4 4=5
label  			define lblINR 1 "No item missing" 2 "One item missing" 3 "Two items missing" 4 "Three items missing" 5 "Four or more items missing" 87 "Unit Non-Response"
label  			values INR_sum_gen lblINR		

* No. of persons <14 years in household
tab 			p742001, m 	
gen 			u14_1=.
recode 			u14_1 .=1 if p742001==1
recode 			u14_1 .=0 if p742001>1
gen 			u14_2=.
recode 			u14_2 .=1 if p742001==2
recode 			u14_2 .=0 if p742001<2 | p742001>2
gen 			u14_3=.
recode 			u14_3 .=1 if p742001==3
recode 			u14_3 .=0 if p742001<3 | p742001>3
gen 			u14_4plus=.
recode 			u14_4plus .=1 if p742001>=4
recode 			u14_4plus .=0 if p742001<4


* Householdvisit for child testing and/or child CASI 
gen				visit_gen=.
recode 			visit_gen .=1 if (tx8600m<99 |  tx8610m<99 | tx8600y<9999 | tx8610y<9999)
recode 			visit_gen .=0
label  			var visit_gen "Home visit (Child CAPI / TBT)"
label 			value visit_gen lblny	
tab				visit_gen, m

save 		 	"$work/data_02_preparation.dta", replace
