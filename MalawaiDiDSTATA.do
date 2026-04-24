*--------------------------------------------------*
* Impact Evaluation: DiD (Marriage Below 18)
*--------------------------------------------------*

clear all
set more off

cd "C:\Users\senan\OneDrive\Desktop"

*----------------------*
* 1. Load BL Dataset   *
*----------------------*
import delimited "archive_Caregiver_BL.csv", clear varnames(1)

* Ensure consistent ID
rename sidf ssid

save "BLdata.dta", replace

* Keep relevant variables
use "BLdata.dta", clear
keep ssid treatment cg8_4

gen time = 0
save "BL_clean.dta", replace

* Create treatment-only dataset
keep ssid treatment
save "BL_treatment.dta", replace

*----------------------*
* 2. Load ML Dataset   *
*----------------------*
import delimited "archive_Caregiver_ML.csv", clear varnames(1)
save "MLdata.dta", replace

use "MLdata.dta", clear

* Merge treatment from BL
merge 1:1 ssid using "BL_treatment.dta"

* Keep matched observations only
keep if _merge == 3
drop _merge

keep ssid treatment cg8_4

gen time = 1
save "ML_clean.dta", replace

*----------------------*
* 3. Combine Datasets  *
*----------------------*
use "BL_clean.dta", clear
append using "ML_clean.dta"

*----------------------*
* 4. Create Outcome    *
*----------------------*
gen MarriageB18 = .

replace MarriageB18 = 1 if trim(upper(cg8_4)) == "YES"
replace MarriageB18 = 0 if trim(upper(cg8_4)) == "NO"

label define marlbl 0 "No" 1 "Yes"
label values MarriageB18 marlbl

*----------------------*
* 5. DiD Variables     *
*----------------------*
gen post = (time == 1)
gen treat = (treatment == "Treatment")
gen did = treat * post

*----------------------*
* 6. Regression        *
*----------------------*
reg MarriageB18 treat post did

*----------------------*
* 7. Collapse Means    *
*----------------------*
collapse (mean) MarriageB18, by(time treatment)

* Create label for plotting
gen label_val = string(MarriageB18, "%4.3f")

*----------------------*
* 8. Visualization     *
*----------------------*
twoway ///
(scatter MarriageB18 time if treatment=="Treatment", ///
    mcolor(green) msymbol(circle) ///
    mlabel(label_val) mlabposition(12) mlabsize(small)) ///
(line MarriageB18 time if treatment=="Treatment", sort lcolor(green)) ///
(scatter MarriageB18 time if treatment=="Comparison", ///
    mcolor(black) msymbol(square) ///
    mlabel(label_val) mlabposition(12) mlabsize(small)) ///
(line MarriageB18 time if treatment=="Comparison", sort lcolor(black)), ///
legend(order(2 "Treatment" 4 "Comparison")) ///
title("Difference-in-Differences Plot") ///
xtitle("Time (0 = Baseline, 1 = Midline)") ///
ytitle("Proportion agreeing")

*----------------------*
* 9. Export Graph      *
*----------------------*
graph export "DiD_plot.png", replace