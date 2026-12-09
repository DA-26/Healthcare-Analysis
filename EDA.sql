-- Eploratory Data Analysis

Select *
from patients_staging
order by charlson_index desc;

-- patients with highest charlson index
Select max(charlson_index), min(charlson_index)
from patients_staging;

select *
from patients_staging 
where charlson_index = 7;
-- 1 entry returned

select *
from patients_staging
where charlson_index = 0;
-- 53,077 entries returned

-- which pt. disposition has the most revenue
select discharge_disposition, sum(total_charges_usd)
from outcomes_staging
group by discharge_disposition
order by 2 desc;

-- date range for the recorded hospital admissions
select min(admission_date), max(admission_date)
from outcomes_staging;

-- admission revenue by insurance type
select insurance_type, sum(total_charges_usd)
from
(outcomes_staging oc
inner join patients_staging pt
on oc.patient_id = pt.patient_id)
group by insurance_type
order by 2 desc;

-- disease with highest medication prescription
select indication, count(distinct patient_id)
from medications_staging
group by indication
order by 2 desc;

-- medication with the most prescriptions
select medication, count(distinct patient_id)
from medications_staging
group by medication
order by 2 desc;


-- patient profiles of admitted pts
select *
from
(outcomes_staging oc
inner join patients_staging pt
on oc.patient_id = pt.patient_id);

-- patients admitted each year
select *
from outcomes_staging;

select year(admission_date), count(patient_id)
from outcomes_staging
group by year(admission_date)
order by 1 desc;

-- average medications adherance pact
select *
from medications_staging;

select medication, avg(adherence_pct)
from medications_staging
group by medication
order by 2 desc;

-- total admissions by month
select substring(admission_date,1,7) as `Month`, count(patient_id)
from outcomes_staging
group by `Month`
order by 1 asc;

-- rolling sum of admissions
With Rolling_Total as 
(select substring(admission_date,1,7) as `Month`, count(patient_id) as Total_Admissions
from outcomes_staging
group by `Month`
order by 1 asc)
select `Month`, Total_Admissions, sum(Total_Admissions) over(order by `Month`) as Rolling_Total
From Rolling_Total;

-- Total admissions by insurance 
Select insurance_type, count(oc.patient_id)
from
(outcomes_staging oc
inner join patients_staging pt
on oc.patient_id = pt.patient_id)
group by insurance_type
order by 2 desc;

-- Total admissions by year per insurance_type
Select insurance_type, year(oc.admission_date), count(oc.patient_id)
from
(outcomes_staging oc
inner join patients_staging pt
on oc.patient_id = pt.patient_id)
group by insurance_type, year(oc.admission_date)
order by 3 desc;

-- ranking admissions by insurance type 
With Insurance_Year (Insurance, Years, Total_Admissions) as 
(Select insurance_type, year(oc.admission_date), count(oc.patient_id)
from
(outcomes_staging oc
inner join patients_staging pt
on oc.patient_id = pt.patient_id)
group by insurance_type, year(oc.admission_date)
)
select *, dense_rank() over (partition by Years order by Total_Admissions desc) as Ranking
from Insurance_Year
order by Ranking ASC;

-- ranking insurance by admissions per year
With Insurance_Year (Insurance, Years, Total_Admissions) as 
(Select insurance_type, year(oc.admission_date), count(oc.patient_id)
from
(outcomes_staging oc
inner join patients_staging pt
on oc.patient_id = pt.patient_id)
group by insurance_type, year(oc.admission_date)
), Insurance_Year_Rank as 
(select *, dense_rank() over (partition by Years order by Total_Admissions desc) as Ranking
from Insurance_Year)
select*
from Insurance_Year_Rank;
