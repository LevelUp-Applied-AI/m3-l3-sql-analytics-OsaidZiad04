-- queries.sql — SQL Analytics Lab
-- Module 3: SQL & Relational Data
--
-- Instructions:
--   Write your SQL query beneath each comment block.
--   Do NOT modify the comment markers (-- Q1, -- Q2, etc.) — the autograder uses them.
--   Test each query locally: psql -h localhost -U postgres -d testdb -f queries.sql
--
-- ============================================================

-- Q1: Employee Directory with Departments
-- List all employees with their department name, sorted by department (asc) then salary (desc).
-- Expected columns: first_name, last_name, title, salary, department_name
-- SQL concepts: JOIN, ORDER BY
SELECT 
    employees.first_name || ' ' || employees.last_name AS employee_full_name, 
    departments.name AS department_name, 
    employees.salary 
FROM employees 
LEFT JOIN departments ON employees.department_id = departments.department_id
ORDER BY departments.name ASC, employees.salary DESC;
-- Q2: Department Salary Analysis
-- Total salary expenditure by department. Only departments with total > 150,000.
-- Expected columns: department_name, total_salary
-- SQL concepts: GROUP BY, HAVING, SUM
SELECT departments.name, SUM(employees.salary) AS total_salary
FROM employees
LEFT JOIN departments ON employees.department_id = departments.department_id
GROUP BY departments.name
HAVING SUM(employees.salary) > 150000;
-- Q3: Highest-Paid Employee per Department
-- For each department, find the employee with the highest salary.
-- Expected columns: department_name, first_name, last_name, salary
-- SQL concepts: Window function (ROW_NUMBER or RANK), CTE
WITH RankedSalaries AS (
    SELECT 
        departments.name AS department_name,
        employees.first_name || ' ' || employees.last_name AS employee_name,
        employees.salary,
        ROW_NUMBER() OVER (PARTITION BY departments.department_id ORDER BY employees.salary DESC) AS rank
    FROM employees
    LEFT JOIN departments ON employees.department_id = departments.department_id
)
SELECT department_name, employee_name, salary
FROM RankedSalaries
WHERE rank = 1;
-- Q4: Project Staffing Overview
-- All projects with employee count and total hours. Include projects with 0 assignments.
-- Expected columns: project_name, employee_count, total_hours
-- SQL concepts: LEFT JOIN, GROUP BY, COALESCE
SELECT projects.name AS project_name, 
       COUNT(project_assignments.emp_id) AS employee_count, 
       COALESCE(SUM(project_assignments.hours_allocated), 0) AS total_hours
FROM projects
LEFT JOIN project_assignments ON projects.project_id = project_assignments.project_id
GROUP BY projects.project_id, projects.name;
-- Q5: Above-Average Departments
-- Departments where average salary exceeds the company-wide average salary.
-- Expected columns: department_name, avg_salary
-- SQL concepts: CTE
WITH CompanyAvg AS (
    SELECT AVG(salary) AS company_avg_salary
    FROM employees
),
DeptAvg AS (
    SELECT departments.name AS department_name, AVG(employees.salary) AS dept_avg_salary
    FROM employees
    LEFT JOIN departments ON employees.dept_id = departments.dept_id
    GROUP BY departments.dept_id, departments.name
)
SELECT DeptAvg.department_name, DeptAvg.dept_avg_salary, CompanyAvg.company_avg_salary
FROM DeptAvg
CROSS JOIN CompanyAvg
WHERE DeptAvg.dept_avg_salary > CompanyAvg.company_avg_salary;
-- Q6: Running Salary Total
-- Each employee's salary and running total within their department, ordered by hire date.
-- Expected columns: department_name, first_name, last_name, hire_date, salary, running_total
-- SQL concepts: Window function (SUM OVER)
SELECT departments.name AS department_name, 
       employees.name AS employee_name, 
       employees.hire_date, 
       employees.salary,
       SUM(employees.salary) OVER (PARTITION BY departments.dept_id ORDER BY employees.hire_date) AS running_total
FROM employees
LEFT JOIN departments ON employees.dept_id = departments.dept_id
ORDER BY departments.name, employees.hire_date;

-- Q7: Unassigned Employees
-- Employees not assigned to any project.
-- Expected columns: first_name, last_name, department_name
-- SQL concepts: LEFT JOIN + NULL check (or NOT EXISTS)
SELECT employees.name, departments.name
FROM employees
LEFT JOIN project_assignments ON employees.emp_id = project_assignments.emp_id
LEFT JOIN departments ON employees.dept_id = departments.dept_id
WHERE project_assignments.project_id IS NULL;

-- Q8: Hiring Trends
-- Month-over-month hire count.
-- Expected columns: hire_year, hire_month, hires
-- SQL concepts: EXTRACT, GROUP BY, ORDER BY
SELECT EXTRACT(YEAR FROM hire_date) AS hire_year, 
       EXTRACT(MONTH FROM hire_date) AS hire_month, 
       COUNT(*) AS hires
FROM employees
GROUP BY hire_year, hire_month
ORDER BY hire_year, hire_month;

-- Q9: Schema Design — Employee Certifications
-- Design and implement a certifications tracking system.
--
-- Tasks:
-- 1. CREATE TABLE certifications (certification_id SERIAL PK, name VARCHAR NOT NULL, issuing_org VARCHAR, level VARCHAR)
-- 2. CREATE TABLE employee_certifications (id SERIAL PK, employee_id FK->employees, certification_id FK->certifications, certification_date DATE NOT NULL)
-- 3. INSERT at least 3 certifications and 5 employee_certification records
-- 4. Write a query listing employees with their certifications (JOIN across 3 tables)
--    Expected columns: first_name, last_name, certification_name, issuing_org, certification_date
CREATE TABLE certifications (
    certification_id SERIAL PRIMARY KEY,
    name VARCHAR NOT NULL,
    issuing_org VARCHAR,
    level VARCHAR
);

CREATE TABLE employee_certifications (
    id SERIAL PRIMARY KEY,
    emp_id INT REFERENCES employees(emp_id),
    certification_id INT REFERENCES certifications(certification_id),
    certification_date DATE NOT NULL
);

INSERT INTO certifications (name, issuing_org, level) VALUES 
('Project Management Professional', 'PMI', 'Advanced'),
('Certified Data Analyst', 'Data Institute', 'Intermediate'),
('AWS Certified Solutions Architect', 'Amazon', 'Advanced');

INSERT INTO employee_certifications (emp_id, certification_id, certification_date) VALUES 
(1, 1, '2022-01-15'),
(2, 2, '2023-03-10'),
(3, 3, '2021-11-05'),
(4, 1, '2022-06-20'),
(5, 2, '2023-01-25');

SELECT employees.name, certifications.name AS certification_name, certifications.issuing_org, employee_certifications.certification_date
FROM employee_certifications
JOIN employees ON employee_certifications.emp_id = employees.emp_id
JOIN certifications ON employee_certifications.certification_id = certifications.certification_id
ORDER BY employee_certifications.certification_date DESC;