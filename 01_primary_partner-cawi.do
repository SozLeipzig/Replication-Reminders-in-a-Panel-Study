*****************************
** NEPS B155: Partner CAWI **
*****************************

* Date: 		7 December 2025
* Data version: NEPS Starting Cohort 1 (Newborns) 11-0-0

do 				00_config.do  		// Stata Version, globals etc. 
capture log close
log using 		"${output}\partner_cawi_20251207.log", replace

*************** SUF
use 			${dir}/SC1_CohortProfile_O_11-0-0.dta, clear
label lang	 	en
keep 			ID_t wave ///
				tx8600m tx8610m tx8600y tx8610y ///  Identifier household visit (child interview/testing)
				tx80534 /// 						 Data available: partner survey
				tx80220 /// 						 Participation/drop-out status parent survey
				tx80523 // 							 Data available: parent survey					
bysort ID_t (wave): egen tx80523_gen=sum(tx80523) // Past participation behaviour	
label  			var tx80523_gen "Total number of interviews (anchor)" 		
save 		 	"$data/temp1_cohort.dta", replace 		

use 			${dir}/SC1_MethodsCAPI_O_11-0-0.dta, clear
label lang	 	en
keep 			ID_t wave ///
				px80212 /// 						 Change of anchor person
				tx80140 /// 						 Online target person CAWI
				tx80141 ///  	                  	 Participation: partner CAWI
				tx80142 //							 1st reminder (partner CAWI) received
bysort ID_t (wave): egen px80212_gen=max(px80212) // Change of anchor person since panel inception
label  			var px80212_gen "At least one chance of anchor since panel inception"
label 			define lblny 0 "No" 1 "Yes"
label  			values px80212_gen lblny 
save 		 	"$data/temp2_methods.dta", replace
		
use 			${dir}/SC1_pPartner_O_11-0-0.dta, clear // Important: Var c731802_g2 information from the partner himself; 
														// analysis is working with proxies = information from the anchor (e. g. p731852_g2 from pParent)
label lang	 	en
				* Item Non-Response
egen 			INR_gen=anycount(cb01010 cb01020 cb01030 cb01040 cb01050 c66601a c31035a c31135a ///
							c514001 c514002 c514003 c514004 c514005 c514009 cc16000 cc16010 ///
							cc16020 cc16030 cc16040 cc16050 cc16060 cc16070 cc16080 cc16090 ///
							ca0206a ca0206b ca0206d ca0206e ca02050 cc02080 cc02090 cc02060 ///
							cc02070 cc02100 cc02110 cc03100 cc03110 cc03120 cc03130 cc03140 ///
							cc03080 cc03090 ca03030 ca03040 ca03050 c521001 c517100 c731801 ///
							c731810 c731901 c731915 c30300a c30300c), values(-98 -97 -91) // No filter questions
label 			var INR_gen "Item Non-Response"
foreach     	var of varlist cx80211-c30300c {
				rename	`var' `var'_partner
				} 									// To aviod confusion with similar sounding VARnames (partner vs. proxy) 
save 		 	"$data/temp3_partner.dta", replace				

use 			${dir}/SC1_pParent_O_11-0-0.dta, clear
label lang	 	en
				* Preparation of income for imputation from previous waves
order 			ID_t wave p510005* p510006* p510007 p510008 p510009 p731915		

xtset 			ID_t wave
generate 		p510005_g1_L1 = L1.p510005_g1
scatter 		p510005_g1 p510005_g1_L1 if wave == 11
tab     		p510005_g1 p510005_g1_L1  if wave == 11 & p510005_g1   < 100, mis 

generate 		p510005_g1_L2 = L2.p510005_g1
scatter 		p510005_g1    p510005_g1_L2 if wave == 11
tab     		p510005_g1    p510005_g1_L2 if wave == 11 & p510005_g1 < 100, mis 
tab     		p510005_g1_L1 p510005_g1_L2 if wave == 11 & p510005_g1 < 100, mis 

by ID_t: 		carryforward p403000 	 	/// Country of birth partner & parents
				p731852_g2 p731802_g2,	 /// CASMIN Highest educational qualification partner & anchor
				gen(p403000_gen  ///
				p731852_g2_gen p731802_g2_gen) 				 
keep 			ID_t wave p403000* p731852_g2_gen p731852_g2 p731802_g2_gen  p731802_g2  ///
				p510005_g1_L1 p510005* p510006*  p510007 p510008  p510009 p731915 ///
				pc03080 pc03090 pa03030 pa03040 pa03050 p741001 p742001 ///
				p731111 p731112 p731119 p731116 p731117 p400090_g2* p400070_g2*	
save 		 	"$data/temp4_parent.dta", replace				

* Merge SUF	
use 			"$data/temp1_cohort.dta", clear	
merge 			1:1 ID_t wave using "$data/temp2_methods.dta"
rename 			_merge _merge_methods	
merge 			1:1 ID_t wave using "$data/temp3_partner.dta"
rename 			_merge _merge_partner
merge 			1:1 ID_t wave using "$data/temp4_parent.dta"
rename 			_merge _merge_parent

* Check: Missing on VARs that are relevant for analysis; "keep if wave==11" afterwards
					** 1. No Missings for....
					tab 			px80212_gen if tx80140==1, m 	// Chance of anchor since panel inception
					tab 			tx80142 if tx80140==1, m 		// 1st reminder (partner CAWI) received
					tab 			tx80141 if tx80140==1, m  		// Participation: partner CAWI 
					tab 			tx80523_gen if tx80140==1, m 	// Total number of interviews (anchor)
					tab 			p742001 if tx80140==1, m  		// Persons <14 in the household  
					** 2. Parental conflicts
					egen 			temp1=anycount(pc03080 pc03090 pa03030 pa03040 pa03050), values(-98 -97 -91 -54) 	
					tab 			temp1 if tx80140==1 & wave==11, m 		// One case with missings on all variables
					foreach     	var in pc03080 pc03090 pa03030 pa03040 pa03050 {
									by ID_t: 		carryforward	`var' if (`var'>-54 & `var'<.), gen(`var'_gen)
									bysort ID_t (wave): replace `var'_gen=`var'[_n-1] if `var'_gen ==-98 & `var'[_n-1]!=. & wave==11 & temp1==5
									}
					drop 			temp1
					egen 			temp2=anycount(pc03080_gen pc03090_gen pa03030_gen pa03040_gen pa03050_gen), values(-98 -97 -91 -54)
					tab 			temp2 if tx80140==1 & wave==11, m
					drop 			temp2 pc03080 pc03090 pa03030 pa03040 pa03050
					** 3. Country of birth partner; Immigration status
					tab 			p403000_gen if tx80140==1, m  	// 3 missings  - 
					* tab 			ID_t if (p403000_gen <0 | p403000_gen>9999 ) & tx80140==1 // all 3 cases: biological parent as in wave 1 --> carryforward
					foreach     	var in p403000_gen {
									bysort ID_t (wave): replace `var'=`var'[_n-10] if (`var'==-98 | `var'==-97 | `var'==.) & wave==11 & p731117==p731117[_n-10]	
													}
					tab 			p403000_gen if tx80140==1, m 	// No more missings	
					drop 			p403000
					** 4. Educational qualification partner
					tab 			p731852_g2_gen if tx80140==1, m
					* tab 			ID_t if p731852_g2_gen==-55 & tx80140==1 	// biological parent as in wave 1 --> carryforward
					foreach     	var in p731852_g2_gen {
									bysort ID_t (wave): replace `var'=`var'[_n-10] if (`var'==-55) & wave==11 & p731117==p731117[_n-10]	
									}	
					tab 			p731852_g2_gen if tx80140==1, m // No more missings	
					drop 			p731852_g2
					** 5. Educational qualification anchor	
					tab 			p731802_g2_gen if tx80140==1, m // 1 missing
					* tab 			ID_t if p731802_g2_gen==-55 & tx80140==1 	// biological parent as in wave 1 --> carryforward
					foreach     	var in p731802_g2_gen {
									bysort ID_t (wave): replace `var'=`var'[_n-10] if (`var'==-55) & wave==11 & p731117==p731117[_n-10]	
									}
					tab 			p731802_g2_gen if tx80140==1, m // No more missings	
					drop 			p731802_g2
					** 6. Household size
					tab 			p741001 if tx80140==1, m  		// 1 Missing
					* tab 			ID_t if p741001<0 & tx80140==1 // At least same persons as last wave in household --> carryforward
					gen 			p741001_gen=p741001
					foreach     	var in p741001_gen {
									bysort ID_t (wave): replace `var'=`var'[_n-2] if (`var'==-98) & wave==11 & p742001==p742001[_n-2]	& p731111==p731111[_n-2]	
									}
					tab 			p741001_gen if tx80140==1, m 	// No more missings	
					drop 			p741001

keep			if wave==11	
save 		 	"$data/temp5_suf_complete_merge.dta", replace	

*************** Para/Process Data
use 			${para}/B155_T_Methoden_CATI_C22.dta, clear // Methods data (ONREAL, EINL_DAT, REMINDER1*)	
keep 			ID_t EINL_DAT REMINDER1_DAT		// Same date (12oct2022) for the reminder for all cases if tx80142==1 
save 		 	"$data/temp6_methoden_c22.dta", replace	

use 			${para}/B155_T_QS_C22.dta, clear // Data parent interview
gen 			intdate_gen=mdy(intm, intt, inty)
format			intdate %td
label  			var intdate_gen "Date CATI"
keep 			ID_t intdate_gen
save 		 	"$data/temp7_parents_c22.dta", replace	

use 			${para}/B155_T_CAWI_Partner_C22.dta, clear // CAWI: Start and end date, duration, breakcount --> not part of the SUF; at least tx8630m corresponds the month in beg-/enddat1
keep 			ID_t begdat1 enddat1 dauer breakcount
save 		 	"$data/temp8_partner_c22.dta", replace	

*************** merge
use 			"$data/temp5_suf_complete_merge.dta", clear
merge 			1:1 ID_t using "$data/temp6_methoden_c22.dta"
rename 			_merge _merge_para_methods
merge 			1:1 ID_t using "$data/temp7_parents_c22.dta"
rename 			_merge _merge_para_parents
merge 			1:1 ID_t using "$data/temp8_partner_c22.dta"
rename 			_merge _merge_para_partner

*************** Keep only target ID's for the analysis sample 
keep if 		tx80140 == 1 							// Only ID's that received an invitation for the partner's CAWI (n=1.529)
count
		
* Recoding missing Values
nepsmiss 	 	_all		

numlabel 		_all, add force	

save 		 	"$work/data_01_primary.dta", replace	

!del			/q "$data"\*"
