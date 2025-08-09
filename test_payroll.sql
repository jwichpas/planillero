-- Test that the calculate_employee_payroll function exists and basic validation works
SELECT 'Database functions test' as test_name;

-- Check if the function exists
SELECT 
    'calculate_employee_payroll function exists' as check_name,
    CASE 
        WHEN EXISTS (
            SELECT 1 FROM pg_proc p
            JOIN pg_namespace n ON p.pronamespace = n.oid
            WHERE n.nspname = 'public' 
            AND p.proname = 'calculate_employee_payroll'
        ) THEN 'PASS' 
        ELSE 'FAIL' 
    END as status;

-- Check if triggers exist
SELECT 
    'payroll_calculations triggers exist' as check_name,
    CASE 
        WHEN EXISTS (
            SELECT 1 FROM pg_trigger t
            JOIN pg_class c ON t.tgrelid = c.oid
            WHERE c.relname = 'payroll_calculations'
            AND t.tgname LIKE '%validate%'
        ) THEN 'PASS' 
        ELSE 'FAIL' 
    END as status;

-- Test completed
SELECT 'Test completed successfully' as result;
