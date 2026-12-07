create database HR_Analytics;
use HR_Analytics;
select * from hr_analytics limit 10;
select count(*) as Total_Rows from hr_analytics;

drop table hr_analytics;
use hr_analytics;
show tables;
select *
from dim_departments;
-- Analyze employee count by department
SELECT
dim_departments.DepartmentID,
dim_departments.DepartmentName,
COUNT(dim_employees.EmployeeID) AS employee_count
FROM dim_employees
INNER JOIN dim_departments
ON dim_employees.DepartmentID = dim_departments.DepartmentID
group by
dim_departments.DepartmentID,
dim_departments.DepartmentName
ORDER BY employee_count DESC;
-- employee count by EmploymentStatus
SELECT EmploymentStatus,
COUNT(*) As employee_count
FROM dim_employees
Group by EmploymentStatus;
-- Attrition rate by department
SELECT
dim_departments.DepartmentName,
COUNT(dim_employees.EmployeeID) AS total_employees,
SUM(
CASE
WHEN dim_employees.EmploymentStatus = "Terminated"
THEN 1
ELSE 0
END) AS Terminated_employees,
ROUND(100.0 * SUM(
CASE
WHEN dim_employees.EmploymentStatus = "Terminated"
THEN 1
ELSE 0
END) / NULLIF(COUNT(dim_employees.EmployeeID),0),2) AS Attrition_rate
FROM dim_employees
INNER JOIN dim_departments
ON dim_employees.DepartmentID = dim_departments.DepartmentID
GROUP BY
dim_departments.DepartmentID,
dim_departments.DepartmentName
ORDER BY Attrition_rate desc;
-- Business insight: Sales has the highest attrition rate among the five visible departments, at 12.20%.

-- Attrition by job role
SELECT
dim_employees.JobTitle,
COUNT(dim_employees.EmployeeID) AS total_employees,
SUM(
CASE
WHEN dim_employees.EmploymentStatus = "Terminated"
THEN 1
ELSE 0
END) AS Terminated_employees
FROM dim_employees
GROUP BY dim_employees.JobTitle
ORDER BY Terminated_employees DESC;
-- Attrition Rate by Job Role
SELECT
dim_employees.JobTitle,
COUNT(dim_employees.EmployeeID) AS total_employees,
SUM(
CASE
WHEN dim_employees.EmploymentStatus = "Terminated"
THEN 1
ELSE 0
END) AS Terminated_employees,
Round(100.0*SUM(
CASE
WHEN dim_employees.EmploymentStatus = "Terminated"
THEN 1
ELSE 0
END) / NULLIF(COUNT(dim_employees.EmployeeID),0),2) AS Attrition_rate
FROM dim_employees
GROUP BY dim_employees.JobTitle
ORDER BY Attrition_rate DESC;

-- compensation analysis
SELECT *
FROM fact_compensation_history;
-- 1) Average salary by department
SELECT
dim_departments.DepartmentName,
AVG(fact_compensation_history.BaseSalary)
FROM dim_employees
INNER JOIN dim_departments
ON dim_employees.DepartmentID = dim_departments.DepartmentID
INNER JOIN fact_compensation_history
ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID
GROUP BY dim_departments.DepartmentName
ORDER BY AVG(fact_compensation_history.BaseSalary) DESC;
-- Business interpretation:Executive and Legal have the highest average base salaries among the three departments returned.
-- Let's calculate current salary correctly
SELECT
EmployeeID,
EffectiveDate,
BaseSalary
FROM fact_compensation_history
ORDER BY EmployeeID,EffectiveDate Desc
LIMIT 20;
-- lets find average salary of all departments
SELECT
dim_departments.DepartmentName,
Round(AVG(fact_compensation_history.BaseSalary),2)
AS AVG_Salary
FROM dim_departments
LEFT JOIN dim_employees
ON dim_departments.DepartmentID = dim_employees.DepartmentID
LEFT JOIN fact_compensation_history
ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID
GROUP BY dim_departments.DepartmentID,
dim_departments.DepartmentName
ORDER BY AVG_Salary desc;
select * from fact_compensation_history;
select * from dim_departments;
select * from dim_employees;
-- finding null values in average salary by departments,checking whether salary is missing or departments having no matching employees
SELECT
dim_departments.DepartmentName,
COUNT(distinct dim_employees.EmployeeID) AS Total_Employees,
COUNT(fact_compensation_history.EmployeeID) AS Salary_Records
FROM dim_departments
LEFT JOIN dim_employees
ON dim_departments.DepartmentID = dim_employees.DepartmentID
LEFT JOIN fact_compensation_history
ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID
GROUP BY dim_departments.DepartmentID,
dim_departments.DepartmentName
ORDER BY dim_departments.DepartmentName;

SELECT
    EmployeeID,
    EffectiveDate,
    BaseSalary,
    CompensationChangeReason
FROM fact_compensation_history
WHERE EmployeeID = 105458
ORDER BY EffectiveDate;
-- latest salary of 105458

SELECT
    EmployeeID,
    EffectiveDate,
    BaseSalary,
    CompensationChangeReason
FROM fact_compensation_history
WHERE EmployeeID = 105458
ORDER BY EffectiveDate DESC
LIMIT 1;
-- calculating he latesh avg salary for every department
-- 1) Finding latest effective date of each employee
SELECT
fact_compensation_history.EmployeeID,
MAX(fact_compensation_history.EffectiveDate) AS Latest_Effective_Date
FROM fact_compensation_history
GROUP BY fact_compensation_history.EmployeeID;
-- finding actual latest salary for each employee

SELECT
    fact_compensation_history.EmployeeID,
    fact_compensation_history.EffectiveDate,
    fact_compensation_history.BaseSalary
FROM fact_compensation_history
INNER JOIN (
    SELECT
        EmployeeID,
        MAX(EffectiveDate) AS Latest_Effective_Date
    FROM fact_compensation_history
    GROUP BY EmployeeID
) AS Latest_Salary
    ON fact_compensation_history.EmployeeID = Latest_Salary.EmployeeID
    AND fact_compensation_history.EffectiveDate = Latest_Salary.Latest_Effective_Date
ORDER BY fact_compensation_history.EmployeeID;
-- Calculate average latest salary by department

SELECT
    dim_departments.DepartmentName,
    COUNT(DISTINCT dim_employees.EmployeeID) AS Total_Employees,
    COUNT(DISTINCT ls.EmployeeID) AS Employees_With_Salary,
    ROUND(AVG(ls.BaseSalary), 2) AS Avg_Latest_Salary
FROM dim_departments

LEFT JOIN dim_employees
    ON dim_departments.DepartmentID = dim_employees.DepartmentID

LEFT JOIN (
    SELECT
        fact_compensation_history.EmployeeID,
        fact_compensation_history.BaseSalary
    FROM fact_compensation_history
    INNER JOIN (
        SELECT
            EmployeeID,
            MAX(EffectiveDate) AS Latest_Date
        FROM fact_compensation_history
        GROUP BY EmployeeID
    ) latest
        ON fact_compensation_history.EmployeeID = latest.EmployeeID
        AND fact_compensation_history.EffectiveDate = latest.Latest_Date
) ls
    ON dim_employees.EmployeeID = ls.EmployeeID

GROUP BY
    dim_departments.DepartmentID,
    dim_departments.DepartmentName

ORDER BY Avg_Latest_Salary DESC;

-- Calculating Total employees, Employee with compensation and without compensation
SELECT
COUNT(distinct dim_employees.EmployeeID) AS Total_Employees,
COUNT(distinct fact_compensation_history.EmployeeID) AS Employee_with_compensation,
COUNT(distinct dim_employees.EmployeeID)
- COUNT(distinct fact_compensation_history.EmployeeID) AS Employee_without_compensation
FROM dim_employees
LEFT JOIN fact_compensation_history
ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID;
-- This means only 134 of the 10,000 employees have a matching EmployeeID in fact_compensation_history.

-- checking whether ID'S are actually matching
SELECT
dim_employees.EmployeeID,
dim_employees.DepartmentID
FROM dim_employees
LEFT JOIN fact_compensation_history
ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID
WHERE fact_compensation_history.EmployeeID IS NULL
LIMIT 20;

-- checking compensation table
SELECT
COUNT(*) AS Total_Salary_Record,
COUNT(distinct EmployeeID) AS Unique_Employees
FROM fact_compensation_history;

-- verifying the relationship between dim_employee and fact compensation history
SELECT
COUNT(distinct dim_employees.EmployeeID) AS Total_Employee,
COUNT(distinct fact_compensation_history.EmployeeID) AS Employee_with_Salary,
COUNT(DISTINCT CASE
WHEN fact_compensation_history.EmployeeID is null THEN
dim_employees.EmployeeID END) AS Employee_without_Salary
FROM dim_employees
LEFT JOIN fact_compensation_history
ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID;

-- checking whether compensation records match employee IDs
SELECT
COUNT(distinct fact_compensation_history.EmployeeID) AS Salary_Employees_ID,
COUNT(DISTINCT dim_employees.EmployeeID) AS Matched_Employees
FROM fact_compensation_history
LEFT JOIN dim_employees
ON fact_compensation_history.EmployeeID = dim_employees.EmployeeID
WHERE dim_employees.EmployeeID IS NOT NULL;

-- Identify employees without compensation records
SELECT
    dim_employees.EmployeeID,
    dim_employees.DepartmentID
FROM dim_employees
LEFT JOIN fact_compensation_history
    ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID
WHERE fact_compensation_history.EmployeeID IS NULL
LIMIT 20;

-- Counting employees without compensation

SELECT
    COUNT(DISTINCT dim_employees.EmployeeID) AS Employees_Without_Compensation
FROM dim_employees
LEFT JOIN fact_compensation_history
    ON dim_employees.EmployeeID = fact_compensation_history.EmployeeID
WHERE fact_compensation_history.EmployeeID IS NULL;

-- Headcount Analysis
describe fact_headcount_monthly;

-- checking headcount data 
SELECT *
FROM fact_headcount_monthly
LIMIT 10;

-- AS snapshotDate is text ,we have to convert it to real date
-- finding the min & max snapshot date
SELECT
MIN(str_to_date(SnapshotDate, "%Y-%m-%d")) AS First_Snapshot,
MAX(str_to_date(SnapshotDate, "%Y-%m-%d")) AS Latest_Snapshot,
COUNT(*) AS Total_records,
COUNT(distinct SnapshotDate) AS Unique_Snapshot_Dates
FROM fact_headcount_monthly;


SELECT
    COUNT(*) AS Total_Rows,
    SUM(
	CASE
	WHEN SnapshotDate IS NULL
	OR TRIM(SnapshotDate) = ''
	THEN 1
	ELSE 0
	END) AS Missing_Dates,
    SUM(
	CASE
	WHEN STR_TO_DATE(
	TRIM(SnapshotDate), '%Y-%m-%d') IS NULL
	THEN 1
	ELSE 0
	END) AS Invalid_Dates
FROM fact_headcount_monthly;

-- Converting date permanently

ALTER TABLE fact_headcount_monthly
MODIFY COLUMN SnapshotDate DATE;

describe fact_headcount_monthly;

-- Verifying the data type 
-- Total Headcount by Snapshot date
SELECT
SnapshotDate,
sum(Headcount) AS Total_headcount
FROM fact_headcount_monthly
GROUP BY SnapshotDate
order by SnapshotDate;

-- Headcount by department and month
SELECT
SnapshotDate,
DepartmentName,
SUM(Headcount) as Total_Headcount
From fact_headcount_monthly
group by
SnapshotDate,
DepartmentName
order by
SnapshotDate,
DepartmentName;

-- headcount growth
with Department_Headcount as (
select
DepartmentName,
SnapshotDate,
sum(Headcount) as Total_headcount
from fact_headcount_monthly
group by DepartmentName, SnapshotDate),
First_snapshot as (
select
DepartmentName,
Total_headcount as First_headcount
from Department_Headcount
where SnapshotDate = (
select
min(SnapshotDate)
from fact_headcount_monthly)),
Latest_snapshot as (
select
DepartmentName,
Total_headcount as Latest_headcount
from Department_Headcount
where SnapshotDate = (
select
max(SnapshotDate)
from fact_headcount_monthly))
select
First_snapshot.DepartmentName,
First_snapshot.First_Headcount,
Latest_snapshot.Latest_Headcount,
Latest_snapshot.Latest_Headcount - First_snapshot.First_Headcount as Headcount_change,
round(
(Latest_snapshot.Latest_Headcount - First_snapshot.First_Headcount)
*100.0 / nullif(First_snapshot.First_Headcount,0),2
)
as Growth_percentage
from First_snapshot
join Latest_snapshot
on First_snapshot.DepartmentName = Latest_snapshot.DepartmentName
order by Growth_percentage desc;

-- headcount growth by location and region
WITH Location_Headcount AS (
    SELECT
        LocationName,
        Region,
        SnapshotDate,
        SUM(Headcount) AS Total_Headcount
    FROM fact_headcount_monthly
    GROUP BY
        LocationName,
        Region,
        SnapshotDate
),
First_Snapshot AS (
    SELECT
        LocationName,
        Region,
        Total_Headcount AS First_Headcount
    FROM Location_Headcount
    WHERE SnapshotDate = (
        SELECT MIN(SnapshotDate)
        FROM fact_headcount_monthly
    )
),
Latest_Snapshot AS (
    SELECT
        LocationName,
        Region,
        Total_Headcount AS Latest_Headcount
    FROM Location_Headcount
    WHERE SnapshotDate = (
        SELECT MAX(SnapshotDate)
        FROM fact_headcount_monthly
    )
)
SELECT
    First_snapshot.LocationName,
    First_snapshot.Region,
    First_snapshot.First_Headcount,
    Latest_snapshot.Latest_Headcount,
    Latest_snapshot.Latest_Headcount - First_snapshot.First_Headcount AS Headcount_Change,
    ROUND(
        (Latest_snapshot.Latest_Headcount - First_snapshot.First_Headcount)
        * 100.0 / NULLIF(First_snapshot.First_Headcount, 0),
        2
    ) AS Growth_Percentage
FROM First_Snapshot
JOIN Latest_Snapshot
    ON First_Snapshot.LocationName = Latest_Snapshot.LocationName
    AND First_Snapshot.Region = Latest_Snapshot.Region
ORDER BY Growth_Percentage DESC;

-- Departments with the highest and lowest headcount
-- Latest headcount by department

WITH Latest_Date AS (
    SELECT MAX(SnapshotDate) AS Latest_Snapshot
    FROM fact_headcount_monthly
)
SELECT
    DepartmentName,
    SUM(Headcount) AS Total_Headcount
FROM fact_headcount_monthly
WHERE SnapshotDate = (
    SELECT Latest_Snapshot
    FROM Latest_Date
)
GROUP BY DepartmentName
ORDER BY Total_Headcount DESC;
-- Lowest headcount department
WITH Latest_Date AS (
    SELECT MAX(SnapshotDate) AS Latest_Snapshot
    FROM fact_headcount_monthly
),
Department_Headcount AS (
    SELECT
        DepartmentName,
        SUM(Headcount) AS Total_Headcount
    FROM fact_headcount_monthly
    WHERE SnapshotDate = (
        SELECT Latest_Snapshot
        FROM Latest_Date
    )
    GROUP BY DepartmentName
)
SELECT
    DepartmentName,
    Total_Headcount
FROM Department_Headcount
ORDER BY Total_Headcount ASC;

-- ## HR Analytics — Headcount Analysis Findings

/*
=========================================
HEADCOUNT ANALYSIS: BUSINESS FINDINGS
=========================================

1. HEADCOUNT TREND
The dataset contains 27 monthly snapshots
from January 2024 to March 2026.

2. DEPARTMENT GROWTH
Finance grew from 513 to 598 employees.
Growth: 85 employees (16.57%).

Operations grew from 925 to 1064 employees.
Growth: 139 employees (15.03%).

3. LOCATION GROWTH
Las Vegas grew from 809 to 931 employees.
Growth: 122 employees (15.08%).

4. BUSINESS RECOMMENDATION
Investigate staffing needs and the reasons
behind growth across departments and locations.
*/

-- Recruitment Analysis
describe fact_candidates;

select *
from fact_candidates
limit 10;

-- Overall recruitment numbers
select
count(*) as Total_applications,
count(distinct CandidateID) AS unique_candidates
from fact_candidates;

-- Calculating applications by recruitment stage
select
CurrentStage,
count(*) as Total_candidates
from fact_candidates
group by CurrentStage
order by Total_candidates desc;

-- Hiring Outcomes

SELECT
CurrentStage,
COUNT(*) AS Total_Candidates
FROM fact_candidates
WHERE CurrentStage = 'Hired'
GROUP BY CurrentStage;

-- Offer acceptance analysis

SELECT
OfferAccepted,
COUNT(*) AS Total_Candidates
FROM fact_candidates
GROUP BY OfferAccepted
ORDER BY Total_Candidates DESC;

-- offer acceptance rate

-- Offer Acceptance Rate

SELECT
SUM(CASE
WHEN OfferAccepted = 'Yes' THEN 1
ELSE 0
END) AS Accepted_Offers,
SUM(CASE
WHEN OfferAccepted = 'No' THEN 1
ELSE 0
END) AS Rejected_Offers,
ROUND(
SUM(CASE WHEN OfferAccepted = 'Yes' THEN 1 ELSE 0 END)
* 100.0 /
NULLIF(
SUM(CASE
WHEN OfferAccepted IN ('Yes', 'No') THEN 1
ELSE 0
END), 0),2) AS Offer_Acceptance_Rate
FROM fact_candidates;

-- Recruitment source analysis
select
Source,
count(*) as Total_applications,
sum(
case when currentStage = "Hired" then 1
else 0
end) as Total_hired,
round(sum(case when CurrentStage = "Hired" then 1
else 0 end)*100.0 / count(*),2) as Hiring_rate_percentage
from fact_candidates
group by Source
order by Total_hired desc;

-- Hiring analysis by job title
-- which job titles have the most successful hires
SELECT
JobTitle,
COUNT(*) AS Total_Applications,
SUM(
CASE
WHEN CurrentStage = 'Hired' THEN 1
ELSE 0
END) AS Total_Hired
FROM fact_candidates
GROUP BY JobTitle
ORDER BY Total_Hired DESC
LIMIT 10;

-- calculating Hiring rate by Job Title

SELECT
JobTitle,
COUNT(*) AS Total_Applications,
SUM(
CASE
WHEN CurrentStage = 'Hired' THEN 1
ELSE 0
END) AS Total_Hired,
ROUND(
SUM(
CASE
WHEN CurrentStage = 'Hired' THEN 1
ELSE 0
END) * 100.0 / COUNT(*),2) AS Hiring_Rate_Percentage
FROM fact_candidates
GROUP BY JobTitle
ORDER BY Hiring_Rate_Percentage DESC
LIMIT 10;

-- Hiring analysis by department
SELECT
    dim_departments.DepartmentName,
    COUNT(*) AS Total_Applications,
    SUM(
        CASE
            WHEN fact_candidates.CurrentStage = 'Hired' THEN 1
            ELSE 0
        END
    ) AS Total_Hired
FROM fact_candidates
JOIN dim_jobs
    ON fact_candidates.JobID = dim_jobs.JobID
JOIN dim_departments
    ON dim_jobs.DepartmentID = dim_departments.DepartmentID
GROUP BY dim_departments.DepartmentName
ORDER BY Total_Hired DESC;

-- overall hiring rate

-- Overall Hiring Rate

SELECT
    COUNT(*) AS Total_Applications,
    SUM(
        CASE
            WHEN fact_candidates.CurrentStage = 'Hired'
            THEN 1
            ELSE 0
        END
    ) AS Total_Hired,
    ROUND(
        SUM(
            CASE
                WHEN fact_candidates.CurrentStage = 'Hired'
                THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS Hiring_Rate_Percentage
FROM fact_candidates;

-- Analyzing hiring by recruitment source

-- Hiring Rate by Recruitment Source

SELECT
    fact_candidates.Source,
    COUNT(*) AS Total_Applications,
    SUM(
        CASE
            WHEN fact_candidates.CurrentStage = 'Hired'
            THEN 1
            ELSE 0
        END
    ) AS Total_Hired,
    ROUND(
        SUM(
            CASE
                WHEN fact_candidates.CurrentStage = 'Hired'
                THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS Hiring_Rate_Percentage
FROM fact_candidates
GROUP BY fact_candidates.Source
ORDER BY Hiring_Rate_Percentage DESC;

-- Hiring by Department — with hiring rate

SELECT
    dim_departments.DepartmentName,
    COUNT(*) AS Total_Applications,
    SUM(
        CASE
            WHEN fact_candidates.CurrentStage = 'Hired'
            THEN 1
            ELSE 0
        END
    ) AS Total_Hired,
    ROUND(
        SUM(
            CASE
                WHEN fact_candidates.CurrentStage = 'Hired'
                THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS Hiring_Rate_Percentage
FROM fact_candidates
JOIN dim_jobs
    ON fact_candidates.JobID = dim_jobs.JobID
JOIN dim_departments
    ON dim_jobs.DepartmentID = dim_departments.DepartmentID
GROUP BY dim_departments.DepartmentName
ORDER BY Hiring_Rate_Percentage DESC;

-- checking fact_employee_current
select *
from fact_employee_current;

-- employee status

SELECT
fact_employee_current.EmploymentStatus,
COUNT(*) AS Total_Employees
FROM fact_employee_current
GROUP BY fact_employee_current.EmploymentStatus;

-- termination records

SELECT
fact_employee_current.TerminationType,
COUNT(*) AS Total_Employees
FROM fact_employee_current
GROUP BY fact_employee_current.TerminationType;

-- overall employee attrition rate

SELECT
    COUNT(*) AS Total_Employees,
    SUM(
        CASE
            WHEN fact_employee_current.EmploymentStatus = 'Terminated'
            THEN 1
            ELSE 0
        END
    ) AS Total_Terminated,
    ROUND(
        SUM(
            CASE
                WHEN fact_employee_current.EmploymentStatus = 'Terminated'
                THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS Attrition_Rate_Percentage
FROM fact_employee_current;

-- Attrition by department

SELECT
    dim_departments.DepartmentName,
    COUNT(*) AS Total_Employees,
    SUM(
        CASE
            WHEN fact_employee_current.EmploymentStatus = 'Terminated'
            THEN 1
            ELSE 0
        END
    ) AS Total_Terminated,
    ROUND(
        SUM(
            CASE
                WHEN fact_employee_current.EmploymentStatus = 'Terminated'
                THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS Attrition_Rate_Percentage
FROM fact_employee_current
JOIN dim_departments
    ON fact_employee_current.DepartmentID = dim_departments.DepartmentID
GROUP BY dim_departments.DepartmentName
ORDER BY Attrition_Rate_Percentage DESC;

-- Attrition by termination type

SELECT
    fact_employee_current.TerminationType,
    COUNT(*) AS Total_Terminated_Employees,
    ROUND(
        COUNT(*) * 100.0 /
        (
            SELECT COUNT(*)
            FROM fact_employee_current
            WHERE fact_employee_current.EmploymentStatus = 'Terminated'
        ),
        2
    ) AS Termination_Type_Percentage
FROM fact_employee_current
WHERE fact_employee_current.EmploymentStatus = 'Terminated'
GROUP BY fact_employee_current.TerminationType
ORDER BY Total_Terminated_Employees DESC;
-- Voluntary exits account for 69% of all terminations. This suggests that investigating why employees choose to leave should be a priority.

-- Analyze attrition by employee demographics

DESCRIBE dim_employee_demographics;

-- checking dim_employee_demographics
SELECT *
FROM dim_employee_demographics
LIMIT 10;

-- Analyze gender distribution
SELECT
    GenderIdentity,
    COUNT(*) AS Total_Employees
FROM dim_employee_demographics
GROUP BY GenderIdentity
ORDER BY Total_Employees DESC;
-- HR insight: Female employees represent the largest group, at 49.93%, followed by male employees at 47.18%. Non-binary employees account for 2.89%.

-- Employee demographics analysis
SELECT
    Ethnicity,
    COUNT(*) AS Total_Employees,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*)
         FROM dim_employee_demographics),
        2
    ) AS Percentage
FROM dim_employee_demographics
GROUP BY Ethnicity
ORDER BY Total_Employees DESC;

-- Veteran status and disability status
SELECT
    VeteranStatus,
    DisabilityStatus,
    COUNT(*) AS Total_Employees
FROM dim_employee_demographics
GROUP BY
    VeteranStatus,
    DisabilityStatus
ORDER BY Total_Employees DESC;


-- Employee education level analysis
SELECT
    EducationLevel,
    COUNT(*) AS Total_Employees,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*)
         FROM dim_employee_demographics),
        2
    ) AS Percentage
FROM dim_employee_demographics
GROUP BY EducationLevel
ORDER BY Total_Employees DESC;

-- Marital Status Distribution
SELECT
    MaritalStatus,
    COUNT(*) AS Total_Employees,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*)
         FROM dim_employee_demographics),
        2
    ) AS Percentage
FROM dim_employee_demographics
GROUP BY MaritalStatus
ORDER BY Total_Employees DESC;

-- hiring and saparation Analysis
DESCRIBE fact_employee_current;

-- checking employee records
select *
from fact_employee_current
limit 10;

-- employee status distribution
select
EmploymentStatus,
count(*) as Total_employees
from fact_employee_current
group by EmploymentStatus
order  by Total_employees desc;

-- Attrition by gender
select
dim_employee_demographics.GenderIdentity,
count(*) AS Total_employees,
sum(
case
when fact_employee_current.EmploymentStatus = "Terminated"
then 1
else 0
end) as Total_employee_terminated,
round(
sum(
case
when fact_employee_current.EmploymentStatus = "Terminated"
then 1
else 0
end) * 100.0 / count(*),2) as Attrition_rate_percentage
from fact_employee_current
join dim_employee_demographics
on fact_employee_current.EmployeeID = dim_employee_demographics.EmployeeID
GROUP BY dim_employee_demographics.GenderIdentity
order by Attrition_rate_percentage desc;

SELECT
    dim_locations.LocationName,
    COUNT(*) AS Total_Employees,
    SUM(CASE
        WHEN fact_employee_current.EmploymentStatus = 'Terminated'
        THEN 1
        ELSE 0
    END) AS Total_Terminated,
    ROUND(
        SUM(CASE
            WHEN fact_employee_current.EmploymentStatus = 'Terminated'
            THEN 1
            ELSE 0
        END) * 100.0 / COUNT(*), 2
    ) AS Attrition_Rate_Percentage
FROM fact_employee_current
JOIN dim_locations
    ON fact_employee_current.LocationID = dim_locations.LocationID
GROUP BY dim_locations.LocationName
ORDER BY Attrition_Rate_Percentage DESC;

SELECT
    COUNT(*),
    COUNT(DISTINCT EmployeeID)
FROM fact_compensation_history;

SELECT
    dim_departments.DepartmentName,
    COUNT(DISTINCT fact_employee_current.EmployeeID) AS Total_Employees,
    COUNT(DISTINCT fact_compensation_history.EmployeeID) AS Employees_With_Salary_Records,
    COUNT(fact_compensation_history.EmployeeID) AS Total_Salary_Records
FROM fact_employee_current
JOIN dim_departments
    ON fact_employee_current.DepartmentID = dim_departments.DepartmentID
LEFT JOIN fact_compensation_history
    ON fact_employee_current.EmployeeID = fact_compensation_history.EmployeeID
WHERE dim_departments.DepartmentName = 'Engineering'
GROUP BY dim_departments.DepartmentName;

SELECT
    COUNT(DISTINCT fact_employee_current.EmployeeID) AS Total_Employees,
    COUNT(DISTINCT fact_compensation_history.EmployeeID) AS Employees_With_Salary_Records
FROM fact_employee_current
LEFT JOIN fact_compensation_history
    ON fact_employee_current.EmployeeID = fact_compensation_history.EmployeeID;



















