# KPI Brief — Levant Tech Solutions

## 1. Employee Utilization Rate
* **Definition:** The percentage of total employees who are currently assigned to at least one project. Calculated by dividing the number of distinct employees in `project_assignments` by the total number of employees.
* **Current value:** 70.00%
* **Interpretation:** A high percentage indicates that the workforce is actively engaged in billable or strategic work, while a low percentage suggests a "bench" of idle employees that may need reassignment.

## 2. Average Salary by Department
* **Definition:** The average salary expenditure per department, calculated using `AVG(salary)` grouped by `department_id`.
* **Current value:** Highest is Engineering with $78166.67, and lowest is Customer Support with $46400.00.
* **Interpretation:** Helps leadership understand salary distribution across the company to ensure pay equity and manage departmental budgets effectively.

## 3. Average Project Team Size
* **Definition:** The average number of employees assigned per project. Calculated by counting total assignments and dividing by the number of active projects.
* **Current value:** 6 employees per project.
* **Interpretation:** Indicates how resources are spread across projects. A very high number might mean projects are overstaffed, while a very low number might indicate risk of project delays due to understaffing.