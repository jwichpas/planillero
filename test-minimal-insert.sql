-- Simplified test function to isolate the problem
-- This will help us identify exactly where the issue is

-- Create a minimal test function
CREATE OR REPLACE FUNCTION test_payroll_insert(
    payroll_uuid UUID,
    employee_uuid UUID
) RETURNS TEXT AS $$
DECLARE
    result_msg TEXT;
    payroll_company_id UUID;
BEGIN
    -- Try to get company_id from payroll
    BEGIN
        SELECT company_id INTO payroll_company_id
        FROM payrolls
        WHERE id = payroll_uuid;
        
        result_msg := 'Found payroll with company_id: ' || payroll_company_id;
    EXCEPTION WHEN OTHERS THEN
        result_msg := 'Error getting payroll: ' || SQLERRM;
        RETURN result_msg;
    END;
    
    -- Try to insert a minimal record
    BEGIN
        INSERT INTO payroll_calculations (
            payroll_id,
            employee_id,
            company_id
        ) VALUES (
            payroll_uuid,
            employee_uuid,
            payroll_company_id
        );
        
        result_msg := result_msg || ' | Successfully inserted minimal record';
    EXCEPTION WHEN OTHERS THEN
        result_msg := result_msg || ' | Error inserting: ' || SQLERRM;
    END;
    
    RETURN result_msg;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
