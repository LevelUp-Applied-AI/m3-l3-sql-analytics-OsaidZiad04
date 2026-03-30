-- ============================================================
-- Tier 1 — Complex Analytics Queries
-- Write a query identifying “at-risk” projects: projects where total allocated hours exceed 80% of the project budget (treat budget as available hours for simplicity). Requires a derived calculation and comparison across joined tables.
-- Write a cross-department analysis query: find employees who are assigned to projects in departments other than their own. This requires a multi-table JOIN with a condition comparing employees.dept_id to projects.dept_id.
-- ============================================================
SELECT 
    p.name AS project_name,
    p.budget AS total_budget_hours,
    SUM(pa.hours_allocated) AS total_allocated_hours
FROM projects p
JOIN project_assignments pa ON p.project_id = pa.project_id
GROUP BY p.project_id, p.name, p.budget
HAVING SUM(pa.hours_allocated) > (p.budget * 0.8);

ALTER TABLE projects ADD COLUMN IF NOT EXISTS department_id INTEGER REFERENCES departments(department_id);

SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    d_emp.name AS employee_department,
    p.name AS project_name,
    d_proj.name AS project_department
FROM employees e
JOIN project_assignments pa ON e.employee_id = pa.employee_id
JOIN projects p ON pa.project_id = p.project_id
JOIN departments d_emp ON e.department_id = d_emp.department_id
JOIN departments d_proj ON p.department_id = d_proj.department_id
WHERE e.department_id != p.department_id;

-- =============================================================
-- Tier 2 — Dynamic Reporting with Views and Functions
-- Create PostgreSQL VIEWs for the most-used queries: a department summary view and a project status view. Explore the difference between standard and materialized views (CREATE MATERIALIZED VIEW).
-- Write a PostgreSQL function (PL/pgSQL) that accepts a department name as input and returns a JSON object with: employee count, total salary, number of active projects. Call the function from psql and from Python.
-- ============================================================
--2.1
CREATE OR REPLACE VIEW department_summary_view AS
SELECT 
    d.name AS department_name, 
    COUNT(e.employee_id) AS employee_count, 
    COALESCE(SUM(e.salary), 0) AS total_salary
FROM departments d
LEFT JOIN employees e ON d.department_id = e.department_id
GROUP BY d.department_id, d.name;

-- Project Status View
CREATE OR REPLACE VIEW project_status_view AS
SELECT 
    p.project_id,
    p.name AS project_name,
    p.budget,
    COUNT(pa.employee_id) AS team_size,
    COALESCE(SUM(pa.hours_allocated), 0) AS total_hours_allocated
FROM projects p
LEFT JOIN project_assignments pa ON p.project_id = pa.project_id
GROUP BY p.project_id, p.name, p.budget;

-- Materialized View
CREATE MATERIALIZED VIEW mv_department_summary AS
SELECT 
    d.name AS department_name, 
    COUNT(e.employee_id) AS employee_count, 
    COALESCE(SUM(e.salary), 0) AS total_salary
FROM departments d
LEFT JOIN employees e ON d.department_id = e.department_id
GROUP BY d.department_id, d.name;
-- 2.2
CREATE OR REPLACE FUNCTION get_dept_summary_json(dept_name VARCHAR)
RETURNS JSON AS $$
DECLARE
    result JSON;
BEGIN
    SELECT json_build_object(
        'employee_count', COUNT(DISTINCT e.employee_id),
        'total_salary', COALESCE(SUM(e.salary), 0),
        'active_projects', COUNT(DISTINCT pa.project_id)
    ) INTO result
    FROM departments d
    LEFT JOIN employees e ON d.department_id = e.department_id
    LEFT JOIN project_assignments pa ON e.employee_id = pa.employee_id
    WHERE d.name = dept_name;

    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- =============================================================
-- Tier 3 Analysis: Schema Migration in Production
-- =============================================================
-- Create salary_history table (DDL)
CREATE TABLE IF NOT EXISTS salary_history (
    history_id SERIAL PRIMARY KEY,
    employee_id INTEGER NOT NULL REFERENCES employees(employee_id),
    salary NUMERIC(10,2) NOT NULL,
    effective_date DATE NOT NULL,
    change_reason VARCHAR(100)
);

-- Migration Script (Backfilling)
INSERT INTO salary_history (employee_id, salary, effective_date, change_reason)
SELECT employee_id, salary, hire_date, 'Initial Migration / Hire Date'
FROM employees;

-- Seeding historical data
INSERT INTO salary_history (employee_id, salary, effective_date, change_reason) 
VALUES (1, 95000.00, '2022-01-01', 'Annual Review 2022');
INSERT INTO salary_history (employee_id, salary, effective_date, change_reason) 
VALUES (2, 70000.00, '2023-06-15', 'Promotion');

--3.1
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    MAX(sh.effective_date) AS last_salary_change,
    e.salary AS current_salary
FROM employees e
JOIN salary_history sh ON e.employee_id = sh.employee_id
GROUP BY e.employee_id, e.first_name, e.last_name, e.salary
HAVING MAX(sh.effective_date) <= CURRENT_DATE - INTERVAL '12 months';
--3.2
SELECT 
    d.name AS department,
    EXTRACT(YEAR FROM sh.effective_date) AS year,
    ROUND(AVG(sh.salary), 2) AS avg_historical_salary
FROM departments d
JOIN employees e ON d.department_id = e.department_id
JOIN salary_history sh ON e.employee_id = sh.employee_id
GROUP BY d.name, year
ORDER BY d.name, year;

/*
=== Tier 3 Analysis: Schema Migration in Production ===

1. Handling Migration with Live Data:
I would execute the migration during off-peak hours (maintenance window) to minimize user impact. I would use database transactions (BEGIN; ... COMMIT;) ensuring that if any part of the backfilling fails, the entire operation rolls back safely. Taking a full database backup right before the execution is also mandatory.

2. Risks of Adding a New Table and Backfilling:
- Table Locking: Running massive INSERTs from the 'employees' table might lock rows, preventing real-time updates from HR applications and causing timeouts.
- Data Inconsistency: If an employee's salary is updated by an application at the exact millisecond the backfilling script is running, we might migrate stale data or miss a record.
- Performance Overhead: High CPU and I/O usage during the backfilling process could slow down the entire database instance for end-users.
*/