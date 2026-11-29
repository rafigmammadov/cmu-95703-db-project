-- Homer Consulting | Part II.B
-- Implementation for odd numbers

-- Question 1
SELECT e.emp_num || ': ' || e.lname || ', ' || e.fname AS "Employee",
       s.name AS "Skill",
       COUNT(t.train_num) AS "Trainings",
       TO_CHAR(MIN(t.date_acquired), 'DD-MON-YY') AS "First Training",
       TRUNC(MONTHS_BETWEEN(TRUNC(SYSDATE),
                            MAX(TRUNC(t.date_acquired)))) AS "Months Since Last"
FROM   employee e
       LEFT JOIN training t ON e.emp_num = t.emp_num
       LEFT JOIN skill s ON t.code = s.code
GROUP  BY e.emp_num, e.lname, e.fname, s.code, s.name
ORDER  BY e.emp_num, s.name;

-- Question 3
-- Each ongoing project has monthly rows followed by its overall total.
-- The total employee count is distinct across all months.
-- NULL hours mean that no hours have been recorded yet.
SELECT p.proj_number || ': ' || p.title AS "Project",
       TO_CHAR(p.start_date, 'DD-MON-YY') AS "Start Date",
       CASE WHEN GROUPING(TRUNC(a.date_assigned, 'MM')) = 1
            THEN 'Total'
            ELSE TO_CHAR(TRUNC(a.date_assigned, 'MM'), 'MON-YYYY')
       END AS "Month",
       COUNT(DISTINCT a.emp_num) AS "Employees",
       SUM(a.hours_used) AS "Hours"
FROM   project p
       LEFT JOIN assignment a ON p.proj_number = a.proj_number
WHERE  p.total_cost IS NULL
GROUP  BY p.proj_number, p.title, p.start_date,
          ROLLUP(TRUNC(a.date_assigned, 'MM'))
HAVING GROUPING(TRUNC(a.date_assigned, 'MM')) = 1
    OR COUNT(a.assign_num) > 0
ORDER  BY p.proj_number, GROUPING(TRUNC(a.date_assigned, 'MM')),
          TRUNC(a.date_assigned, 'MM');

-- Question 5
SELECT e.emp_num || ': ' || e.lname || ', ' || e.fname AS "Employee",
       TO_CHAR(e.hire_date, 'DD-MON-YY') AS "Hire Date",
       t.name AS "Training",
       TO_CHAR(t.date_acquired, 'DD-MON-YY') AS "Training Date",
       TRUNC(t.date_acquired) - TRUNC(e.hire_date) AS "Days Since Hire",
       (SELECT COUNT(DISTINCT a.proj_number)
        FROM   assignment a
        WHERE  a.emp_num = e.emp_num) AS "Projects"
FROM   employee e
       LEFT JOIN training t ON e.emp_num = t.emp_num
WHERE  e.hire_date >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), 3)
AND    e.hire_date <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), 6)
ORDER  BY e.emp_num, t.date_acquired, t.train_num;

-- Question 7
-- Count only projects started in the quarter and their assignments in
-- that same quarter. Count employees once per quarter. Average the
-- recorded hours per project; projects with only NULL hours are
-- excluded from the average because their hours are not yet known.
WITH quarters AS (
    SELECT LEVEL AS quarter_num,
           ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), 3 * (LEVEL - 1)) AS quarter_start,
           ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), 3 * LEVEL) AS quarter_end
    FROM   dual
    CONNECT BY LEVEL <= 4
),
project_hours AS (
    SELECT q.quarter_num, p.proj_number,
           SUM(a.hours_used) AS total_hours
    FROM   quarters q
           JOIN project p ON p.start_date >= q.quarter_start
                         AND p.start_date < q.quarter_end
           LEFT JOIN assignment a ON a.proj_number = p.proj_number
                                 AND a.date_assigned >= q.quarter_start
                                 AND a.date_assigned < q.quarter_end
    GROUP  BY q.quarter_num, p.proj_number
),
quarter_employees AS (
    SELECT q.quarter_num, COUNT(DISTINCT a.emp_num) AS employee_count
    FROM   quarters q
           JOIN project p ON p.start_date >= q.quarter_start
                         AND p.start_date < q.quarter_end
           JOIN assignment a ON a.proj_number = p.proj_number
                            AND a.date_assigned >= q.quarter_start
                            AND a.date_assigned < q.quarter_end
    GROUP  BY q.quarter_num
)
SELECT 'Q' || q.quarter_num AS "Quarter",
       COUNT(h.proj_number) AS "Projects",
       NVL(e.employee_count, 0) AS "Employees",
       ROUND(AVG(h.total_hours), 2) AS "Avg Hours/Project"
FROM   quarters q
       LEFT JOIN project_hours h ON q.quarter_num = h.quarter_num
       LEFT JOIN quarter_employees e ON q.quarter_num = e.quarter_num
GROUP  BY q.quarter_num, e.employee_count
ORDER  BY q.quarter_num;

-- Question 9
-- CROSS JOIN retains all department-skill combinations, including
-- those with no training. RANK assigns the same rank to tied counts.
SELECT d.name AS "Department",
       s.name AS "Skill",
       COUNT(t.train_num) AS "Trainings",
       RANK() OVER (PARTITION BY d.dept_code
                    ORDER BY COUNT(t.train_num) DESC) AS "Rank"
FROM   department d
       CROSS JOIN skill s
       LEFT JOIN employee e ON e.dept_code = d.dept_code
       LEFT JOIN training t ON t.emp_num = e.emp_num
                           AND t.code = s.code
GROUP  BY d.dept_code, d.name, s.code, s.name
ORDER  BY d.name, "Rank", s.name;

-- Question 11
-- Seniority is determined by hire date, earliest first.
SELECT emp_num AS "Emp Num",
       lname AS "Last Name",
       TO_CHAR(hire_date, 'DD-MON-YY') AS "Hire Date",
       department_name AS "Department Managed",
       supervised AS "Direct Reports"
FROM  (SELECT e.emp_num, e.lname, e.hire_date,
              d.name AS department_name,
              (SELECT COUNT(*)
               FROM   employee s
               WHERE  s.super_id = e.emp_num) AS supervised
       FROM   employee e
              LEFT JOIN department d ON d.manager_id = e.emp_num
       ORDER  BY e.hire_date, e.emp_num)
WHERE  ROWNUM <= 4
ORDER  BY hire_date, emp_num;

-- Question 13
-- Include employees with no project history (last project is NULL).
-- If multiple assignments share the latest date, the highest
-- assignment number is used to select one last project.
WITH last_assignment AS (
    SELECT a.emp_num, a.proj_number,
           ROW_NUMBER() OVER (PARTITION BY a.emp_num
                              ORDER BY a.date_assigned DESC,
                                       a.assign_num DESC) AS rn
    FROM   assignment a
)
SELECT e.emp_num || ': ' || e.lname || ', ' || e.fname AS "Employee",
       d.name AS "Department",
       CASE WHEN p.proj_number IS NOT NULL
            THEN p.proj_number || ': ' || p.title
       END AS "Last Project"
FROM   employee e
       JOIN department d ON e.dept_code = d.dept_code
       LEFT JOIN last_assignment a ON e.emp_num = a.emp_num AND a.rn = 1
       LEFT JOIN project p ON a.proj_number = p.proj_number
WHERE  NOT EXISTS (SELECT 1
                   FROM   assignment r
                   WHERE  r.emp_num = e.emp_num
                   AND    r.date_assigned >=
                          ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), 7))
ORDER  BY d.name, e.lname, e.emp_num;
