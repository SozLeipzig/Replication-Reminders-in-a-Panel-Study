********************************
** Analyses Item Non_Response **
** Research Queston 4         **
** Chi Quadrat Test           ** 
********************************
use 			"$work/data_02_preparation.dta", clear
tab	 			INR_sum_gen tx80142 if finished!=., chi col

splitvallabels INR_sum_gen	
catplot 	if finished!=., ///
				over(tx80142) ///
				over(INR_sum_gen) ///
				percent(REMINDER1) ///
				ytitle("Percent", size(small)) ///
				ylabel(0(20)88, labsize(small)) ///
				title("Item Non-Response", span size(medium) color(black)) ///
				blabel(bar, size(vsmall) format(%3.1f)) ///
				intensity(25) ///
				asyvars ///
				legend(position(6) order (1 "No Reminder" 2 "Reminder") ///
				symxsize(*.5) si(small) caption("chi2= 4.71 with 4 d.f.", size(small)) ///
				rows(1) cols(1) region(lcolor(black) fcolor(white) lwidth(medium))) /// 
				graphregion(fcolor(white) lcolor(white) ifcolor(white) icolor(white)) ///
				bar(1, bfcolor(gs1) lcolor(gs0)) ///
				bar(2, bfcolor(gs11) lcolor(gs10)) 	///
				saving("${output}/rq3_20241218", replace)


