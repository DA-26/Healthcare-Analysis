-- 1. Remove Duplicates
-- 2. Standardise data
-- 3. Look at null/blank values
-- 4. Remove columns/rows that are unnecessary

-- Create duplicate tables for the data cleaning to maintain raw data

-- a) For diagnoses
create table diagnoses_staging
like diagnoses;

select*
from diagnoses_staging;

insert diagnoses_staging
select *
from diagnoses;

-- b) For lab_results
create table lab_results_staging
like lab_results;

select*
from lab_results_staging;

insert lab_results_staging
select *
from lab_results;

-- c) For medications
create table medications_staging
like medications;

select*
from medications_staging;

insert medications_staging
select *
from medications;

-- d) For outcomes
create table outcomes_staging
like outcomes;

select*
from outcomes_staging;

insert outcomes_staging
select *
from outcomes;

-- e) For patients
create table patients_staging
like patients;

select*
from patients_staging;

insert patients_staging
select *
from patients;

-- STEP 1. Identifying duplicates

-- a) For diagnoses
select*,
row_number() over(
partition by patient_id, visit_date, visit_type, primary_diagnosis, primary_icd10, secondary_diagnoses, secondary_icd10s, provider_specialty) as row_num
from diagnoses_staging;

with duplicate_cte as 
(select*,
row_number() over(
partition by patient_id, visit_date, visit_type, primary_diagnosis, primary_icd10, secondary_diagnoses, secondary_icd10s, provider_specialty) as row_num
from diagnoses_staging)

select *
from duplicate_cte
where row_num > 1;
-- (no duplicates found)

-- b) For lab_results
select*,
row_number() over(
partition by patient_id, test_date, test_name, value, unit, reference_low, reference_high, flag, is_abnormal, delta_from_normal) as row_num
from lab_results_staging;

with duplicate_cte as 
(select*,
row_number() over(
partition by patient_id, test_date, test_name, value, unit, reference_low, reference_high, flag, is_abnormal, delta_from_normal) as row_num
from lab_results_staging)

select *
from duplicate_cte
where row_num > 1;
-- (no duplicates found)

-- c) For medications
select*,
row_number() over(
partition by patient_id, medication, dose, unit, frequency, indication, start_date, duration_days, is_generic, adherence_pct) as row_num
from medications_staging;

with duplicate_cte as 
(select*,
row_number() over(
partition by patient_id, medication, dose, unit, frequency, indication, start_date, duration_days, is_generic, adherence_pct) as row_num
from medications_staging)

select *
from duplicate_cte
where row_num > 1;
-- (no duplicates found)

-- d) For outcomes
select*,
row_number() over(
partition by admission_id, patient_id, admission_date, discharge_date, length_of_stay_days, icu_admission, icu_days, in_hospital_death, discharge_disposition, readmitted_30d, days_to_readmission, primary_drg, total_charges_usd) as row_num
from outcomes_staging;

with duplicate_cte as 
(select*,
row_number() over(
partition by admission_id, patient_id, admission_date, discharge_date, length_of_stay_days, icu_admission, icu_days, in_hospital_death, discharge_disposition, readmitted_30d, days_to_readmission, primary_drg, total_charges_usd) as row_num
from outcomes_staging)

select *
from duplicate_cte
where row_num > 1;
-- (no duplicates found)

-- e) For patients
select*,
row_number() over(
partition by patient_id, age, sex, bmi, systolic_bp, diastolic_bp, heart_rate, temperature_f, smoking_status, alcohol_use, exercise_level, insurance_type, charlson_index, dx_hypertension, dx_type2_diabetes, dx_hyperlipidemia, dx_obesity, dx_coronary_artery_disease, dx_heart_failure, dx_atrial_fibrillation, dx_chronic_kidney_disease, dx_copd, dx_asthma, dx_depression, dx_anxiety, dx_hypothyroidism, dx_osteoarthritis, dx_type1_diabetes) as row_num
from patients_staging;

with duplicate_cte as 
(select*,
row_number() over(
partition by patient_id, age, sex, bmi, systolic_bp, diastolic_bp, heart_rate, temperature_f, smoking_status, alcohol_use, exercise_level, insurance_type, charlson_index, dx_hypertension, dx_type2_diabetes, dx_hyperlipidemia, dx_obesity, dx_coronary_artery_disease, dx_heart_failure, dx_atrial_fibrillation, dx_chronic_kidney_disease, dx_copd, dx_asthma, dx_depression, dx_anxiety, dx_hypothyroidism, dx_osteoarthritis, dx_type1_diabetes) as row_num
from patients_staging)

select *
from duplicate_cte
where row_num > 1;
-- (no duplicates found)

-- No duplicates found across all 5 tables.

-- STEP 2: Standardizing Data (Finding issues and fixing them)

-- a) diagnoses
select distinct visit_type
from diagnoses_staging;

update diagnoses_staging
set visit_type = 'Telehealth' or 'Outpatient' or 'Emergency' or 'Inpatient'
where visit_type like 'tele%' or 'out&' or 'eme%' or 'inp%';

select distinct primary_diagnosis
from diagnoses_staging;

select distinct secondary_diagnoses
from diagnoses_staging;

select distinct provider_specialty
from diagnoses_staging;

-- breakout secondary diagnoses into individual columns 
select *
from diagnoses_staging;

ALTER TABLE diagnoses_staging
ADD COLUMN secondary_diagnosis VARCHAR(40) GENERATED ALWAYS AS (
  NULLIF(SUBSTRING_INDEX(secondary_diagnoses, '|', 1), '')
) STORED,
ADD COLUMN secondary_diagnosis2 VARCHAR(40) GENERATED ALWAYS AS (
  CASE WHEN LENGTH(secondary_diagnoses) - LENGTH(REPLACE(secondary_diagnoses, '|', '')) >= 1
       THEN SUBSTRING_INDEX(SUBSTRING_INDEX(secondary_diagnoses, '|', 2), '|', -1)
  END
) STORED;

ALTER TABLE diagnoses_staging
  MODIFY COLUMN secondary_diagnosis VARCHAR(40) NULL,
  MODIFY COLUMN secondary_diagnosis2 VARCHAR(40) NULL;
  
alter table diagnoses_staging
drop column secondary_1, 
drop column secondary_2;

alter table diagnoses_staging
drop column secondary_diagnoses;

-- b) lab_results
select distinct test_name
from lab_results_staging;

select distinct flag
from lab_results_staging;

-- No white spaces found in tables

-- STEP 3: Null and Blank values
		-- a) diagnoses
select*
from diagnoses_staging;

select*
from diagnoses_staging
where secondary_diagnoses is null or secondary_diagnoses = ' '; 
		-- 114,137 entries have no secondary diagnoses

		-- b) lab_results
select*
from lab_results_staging;

select*
from lab_results_staging
where delta_from_normal is null or flag = ' '; 
		-- no entries

		-- c) medications
select*
from medications_staging;

select*
from medications_staging
where adherence_pct is null or adherence_pct = ''; 
		-- no entries
        
		-- d) outcomes
select*
from outcomes_staging;

select*
from outcomes_staging
where days_to_readmission is null or days_to_readmission = ' '
and readmitted_30d = 1; 
		-- 9,358 entries have null days to readmission (because they have no readmission after 30days)

		-- e) patients
select*
from patients_staging;

select*
from patients_staging
where exercise_level is null or exercise_level = ' ';
		-- no entries

-- add a column for number of chronic condition
alter table patients_staging
add column num_chronic_conditions TINYINT
generated always as (
    dx_hypertension + dx_type2_diabetes + dx_hyperlipidemia + dx_obesity
  + dx_coronary_artery_disease + dx_heart_failure + dx_atrial_fibrillation
  + dx_chronic_kidney_disease + dx_copd + dx_asthma + dx_depression
  + dx_anxiety + dx_hypothyroidism + dx_osteoarthritis + dx_type1_diabetes
) stored;
        
-- STEP 4: Removing Columns not revelant to the analysis
	-- no null rows in dataset that need removing
		-- a) diagnoses
select*
from diagnoses_staging;

Alter table diagnoses_staging
drop column primary_icd10, 
drop column secondary_icd10s;
		-- dropped code columns for the primary and secondary diagnoses

		-- b) lab_results
select*
from lab_results_staging;

Alter table lab_results_staging
drop column value, 
drop column unit,
drop column reference_low,
drop column reference_high,
drop column delta_from_normal;
		-- only test name, flag and test indication are valid for this analysis

		-- c) medications
select*
from medications_staging;

alter table medications_staging
drop column dose, 
drop column unit;
		-- dase and unit column deleted 
        
		-- d) outcomes
select*
from outcomes_staging;
		-- all fields relevant for EDA
        
		-- e) patients
select*
from patients_staging;

Alter table patients_staging
drop column bmi, 
drop column systolic_bp,
drop column diastolic_bp,
drop column heart_rate,
drop column temperature_f;
		-- columns of dynamic data removed 
        

