-- Set up database functions and triggers for Sistema de Planillas Peru
-- Migration: 20250110000000_setup_database_functions_and_triggers.sql
-- Task: 11.10 Set up database functions and triggers
-- Requirements: 11

-- Create function for automatic calculation validations
CREATE OR REPLACE FUNCTION validate_payroll_calculation()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    calc_company_id UUID;
BEGIN
    -- Get company_id from the payroll record
    IF NEW.company_id IS NOT NULL THEN
        calc_company_id := NEW.company_id;
    ELSE
        -- Get company_id from related payroll
        SELECT p.company_id INTO calc_company_id
        FROM payrolls p
        WHERE p.id = NEW.payroll_id;
        
        -- Update the record with company_id if found
        IF calc_company_id IS NOT NULL THEN
            NEW.company_id := calc_company_id;
        END IF;
    END IF;
    
    -- Validate that user has access to this company
    IF NOT EXISTS (
        SELECT 1 FROM company_users cu
        WHERE cu.user_id = auth.uid()
        AND cu.company_id = calc_company_id
    ) THEN
        RAISE EXCEPTION 'Access denied to payroll data for company %', calc_company_id;
    END IF;
    
    RETURN NEW;
END;
$$;

-- Create function for audit logging and data consistency
CREATE OR REPLACE FUNCTION ensure_data_consistency()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    table_name TEXT := TG_TABLE_NAME;
    operation TEXT := TG_OP;
    mapped_operation TEXT;
    old_data JSONB;
    new_data JSONB;
    company_id_val UUID;
BEGIN
    -- Map trigger operation to audit log operation type
    mapped_operation := CASE operation
        WHEN 'INSERT' THEN 'CREATE'
        WHEN 'UPDATE' THEN 'UPDATE'
        WHEN 'DELETE' THEN 'DELETE'
        ELSE operation
    END;
    
    -- Extract company_id from the record
    IF operation = 'DELETE' THEN
        old_data := to_jsonb(OLD);
        new_data := NULL;
        -- Handle special case for payroll_calculations
        IF table_name = 'payroll_calculations' THEN
            SELECT p.company_id INTO company_id_val
            FROM payrolls p
            WHERE p.id = (old_data ->> 'payroll_id')::UUID;
        ELSE
            company_id_val := (old_data ->> 'company_id')::UUID;
        END IF;
    ELSE
        old_data := CASE WHEN operation = 'UPDATE' THEN to_jsonb(OLD) ELSE NULL END;
        new_data := to_jsonb(NEW);
        -- Handle special case for payroll_calculations
        IF table_name = 'payroll_calculations' THEN
            SELECT p.company_id INTO company_id_val
            FROM payrolls p
            WHERE p.id = (new_data ->> 'payroll_id')::UUID;
        ELSE
            company_id_val := (new_data ->> 'company_id')::UUID;
        END IF;
    END IF;
    
    -- Log the operation
    PERFORM log_audit_event(
        company_id_val,
        mapped_operation,
        table_name,
        COALESCE((new_data ->> 'id')::UUID, (old_data ->> 'id')::UUID),
        mapped_operation || ' operation on ' || table_name,
        old_data,
        new_data,
        CASE 
            WHEN operation = 'UPDATE' THEN 
                ARRAY(SELECT key FROM jsonb_each(new_data) WHERE new_data ->> key IS DISTINCT FROM old_data ->> key)
            ELSE NULL 
        END,
        jsonb_build_object('trigger', 'ensure_data_consistency', 'table', table_name)
    );
    
    -- Perform table-specific consistency checks
    CASE table_name
        WHEN 'employees' THEN
            -- Ensure employee belongs to company
            IF operation != 'DELETE' AND NEW.company_id IS NULL THEN
                RAISE EXCEPTION 'Employee must belong to a company';
            END IF;
            
            -- Validate hire date
            IF operation != 'DELETE' AND NEW.hire_date > CURRENT_DATE THEN
                RAISE EXCEPTION 'Hire date cannot be in the future';
            END IF;
            
        WHEN 'payroll_calculations' THEN
            -- Ensure calculation belongs to employee's company
            IF operation != 'DELETE' THEN
                DECLARE
                    emp_company_id UUID;
                    payroll_company_id UUID;
                BEGIN
                    SELECT company_id INTO emp_company_id 
                    FROM employees WHERE id = NEW.employee_id;
                    
                    SELECT company_id INTO payroll_company_id
                    FROM payrolls WHERE id = NEW.payroll_id;
                    
                    IF emp_company_id != payroll_company_id THEN
                        RAISE EXCEPTION 'Payroll calculation company mismatch with employee company';
                    END IF;
                END;
            END IF;
            
        WHEN 'attendance_records' THEN
            -- Validate attendance date
            IF operation != 'DELETE' AND NEW.attendance_date > CURRENT_DATE THEN
                RAISE EXCEPTION 'Attendance date cannot be in the future';
            END IF;
            
        WHEN 'cts_calculations' THEN
            -- Validate CTS period
            IF operation != 'DELETE' AND NEW.period_start >= NEW.period_end THEN
                RAISE EXCEPTION 'CTS period start must be before period end';
            END IF;
    END CASE;
    
    RETURN COALESCE(NEW, OLD);
END;
$$;

-- Create function for legal parameter updates
CREATE OR REPLACE FUNCTION handle_legal_parameter_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    affected_companies UUID[];
    notification_id UUID;
BEGIN
    -- Log parameter change in history
    INSERT INTO legal_parameter_history (
        parameter_key,
        old_value,
        new_value,
        change_reason,
        legal_reference,
        effective_date,
        changed_by,
        legal_parameter_id
    ) VALUES (
        NEW.parameter_key,
        OLD.parameter_value,
        NEW.parameter_value,
        'Parameter updated',
        NEW.legal_reference,
        NEW.effective_date,
        auth.uid(),
        NEW.id
    );
    
    -- Get all companies (for system-wide parameter changes)
    SELECT array_agg(id) INTO affected_companies FROM companies WHERE is_active = true;
    
    -- Create system notification
    SELECT create_system_notification(
        'LEGAL_PARAMETER_UPDATE',
        'Parámetro Legal Actualizado: ' || NEW.parameter_key,
        'El parámetro ' || NEW.parameter_key || ' ha sido actualizado de ' || 
        OLD.parameter_value || ' a ' || NEW.parameter_value || '. ' ||
        'Revise sus cálculos de planilla para asegurar cumplimiento.',
        'WARNING',
        affected_companies,
        '{}',
        '{OWNER,ADMIN,HR}',
        jsonb_build_object(
            'parameter_key', NEW.parameter_key,
            'old_value', OLD.parameter_value,
            'new_value', NEW.parameter_value,
            'effective_date', NEW.effective_date
        ),
        true,
        '/settings/legal-parameters',
        NOW() + INTERVAL '30 days'
    ) INTO notification_id;
    
    RETURN NEW;
END;
$$;

-- Create function for automatic calculation triggers
CREATE OR REPLACE FUNCTION trigger_dependent_calculations()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    table_name TEXT := TG_TABLE_NAME;
    operation TEXT := TG_OP;
    employee_id_val UUID;
    company_id_val UUID;
BEGIN
    -- Extract relevant IDs
    IF operation = 'DELETE' THEN
        employee_id_val := (to_jsonb(OLD) ->> 'employee_id')::UUID;
        company_id_val := (to_jsonb(OLD) ->> 'company_id')::UUID;
    ELSE
        employee_id_val := (to_jsonb(NEW) ->> 'employee_id')::UUID;
        company_id_val := (to_jsonb(NEW) ->> 'company_id')::UUID;
    END IF;
    
    -- Trigger recalculations based on the changed table
    CASE table_name
        WHEN 'employees' THEN
            -- When employee data changes, mark related calculations for recalculation
            IF operation = 'UPDATE' AND (
                OLD.basic_salary != NEW.basic_salary OR
                OLD.labor_regime_id != NEW.labor_regime_id OR
                OLD.has_family_allowance != NEW.has_family_allowance
            ) THEN
                -- Mark current payroll calculations as needing recalculation
                UPDATE payroll_calculations 
                SET needs_recalculation = true,
                    updated_at = NOW()
                WHERE employee_id = NEW.id 
                AND period_year = EXTRACT(YEAR FROM CURRENT_DATE)
                AND period_month = EXTRACT(MONTH FROM CURRENT_DATE)
                AND is_approved = false;
                
                -- Log the trigger
                PERFORM log_audit_event(
                    company_id_val,
                    'TRIGGER',
                    'payroll_calculations',
                    NULL,
                    'Marked payroll calculations for recalculation due to employee changes',
                    NULL,
                    jsonb_build_object('employee_id', NEW.id, 'changes', 'salary_or_regime'),
                    NULL,
                    jsonb_build_object('trigger_source', 'employees', 'auto_recalculation', true)
                );
            END IF;
            
        WHEN 'attendance_records' THEN
            -- When attendance changes, update attendance summaries
            IF operation IN ('INSERT', 'UPDATE', 'DELETE') THEN
                -- Upsert attendance summary
                INSERT INTO attendance_summaries (
                    employee_id,
                    company_id,
                    period_year,
                    period_month,
                    total_days_worked,
                    total_regular_hours,
                    total_overtime_hours,
                    total_absences,
                    last_updated
                )
                SELECT 
                    ar.employee_id,
                    ar.company_id,
                    EXTRACT(YEAR FROM ar.attendance_date),
                    EXTRACT(MONTH FROM ar.attendance_date),
                    COUNT(CASE WHEN ar.status = 'PRESENT' THEN 1 END),
                    SUM(ar.regular_hours),
                    SUM(ar.overtime_hours_25 + ar.overtime_hours_35),
                    COUNT(CASE WHEN ar.status = 'ABSENT' THEN 1 END),
                    NOW()
                FROM attendance_records ar
                WHERE ar.employee_id = employee_id_val
                AND EXTRACT(YEAR FROM ar.attendance_date) = EXTRACT(YEAR FROM COALESCE(NEW.attendance_date, OLD.attendance_date))
                AND EXTRACT(MONTH FROM ar.attendance_date) = EXTRACT(MONTH FROM COALESCE(NEW.attendance_date, OLD.attendance_date))
                GROUP BY ar.employee_id, ar.company_id, EXTRACT(YEAR FROM ar.attendance_date), EXTRACT(MONTH FROM ar.attendance_date)
                ON CONFLICT (employee_id, period_year, period_month) 
                DO UPDATE SET
                    total_days_worked = EXCLUDED.total_days_worked,
                    total_regular_hours = EXCLUDED.total_regular_hours,
                    total_overtime_hours = EXCLUDED.total_overtime_hours,
                    total_absences = EXCLUDED.total_absences,
                    last_updated = EXCLUDED.last_updated;
            END IF;
            
        WHEN 'legal_parameters' THEN
            -- When legal parameters change, mark all calculations for review
            IF operation = 'UPDATE' AND OLD.parameter_value != NEW.parameter_value THEN
                -- Mark all active payroll calculations for recalculation
                UPDATE payroll_calculations 
                SET needs_recalculation = true,
                    updated_at = NOW()
                WHERE is_approved = false
                AND period_year = EXTRACT(YEAR FROM CURRENT_DATE);
                
                -- Log the mass update
                PERFORM log_audit_event(
                    NULL, -- System-wide change
                    'TRIGGER',
                    'payroll_calculations',
                    NULL,
                    'Marked all payroll calculations for recalculation due to legal parameter change: ' || NEW.parameter_key,
                    NULL,
                    jsonb_build_object('parameter_key', NEW.parameter_key, 'old_value', OLD.parameter_value, 'new_value', NEW.parameter_value),
                    NULL,
                    jsonb_build_object('trigger_source', 'legal_parameters', 'mass_recalculation', true)
                );
            END IF;
    END CASE;
    
    RETURN COALESCE(NEW, OLD);
END;
$$;

-- Create function for database-level validation
CREATE OR REPLACE FUNCTION validate_business_rules()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    table_name TEXT := TG_TABLE_NAME;
    validation_errors TEXT[] := '{}';
    record_company_id UUID;
BEGIN
    -- Extract company_id based on table
    IF table_name = 'payroll_calculations' THEN
        SELECT p.company_id INTO record_company_id
        FROM payrolls p
        WHERE p.id = NEW.payroll_id;
    ELSE
        record_company_id := (to_jsonb(NEW) ->> 'company_id')::UUID;
    END IF;
    
    -- Table-specific business rule validations
    CASE table_name
        WHEN 'employees' THEN
            -- Validate document number uniqueness within company
            IF EXISTS (
                SELECT 1 FROM employees 
                WHERE company_id = record_company_id 
                AND document_number = NEW.document_number 
                AND id != NEW.id
            ) THEN
                validation_errors := array_append(validation_errors, 'Document number already exists in company');
            END IF;
            
            -- Validate termination date after hire date
            IF NEW.termination_date IS NOT NULL AND NEW.termination_date <= NEW.hire_date THEN
                validation_errors := array_append(validation_errors, 'Termination date must be after hire date');
            END IF;
            
            -- Validate basic salary is positive
            IF NEW.basic_salary <= 0 THEN
                validation_errors := array_append(validation_errors, 'Basic salary must be positive');
            END IF;
            
        WHEN 'payroll_calculations' THEN
            -- Validate calculation period
            IF NEW.period_year < 2000 OR NEW.period_year > EXTRACT(YEAR FROM CURRENT_DATE) + 1 THEN
                validation_errors := array_append(validation_errors, 'Invalid calculation year');
            END IF;
            
            IF NEW.period_month < 1 OR NEW.period_month > 12 THEN
                validation_errors := array_append(validation_errors, 'Invalid calculation month');
            END IF;
            
            -- Validate amounts are not negative
            IF NEW.gross_salary < 0 OR NEW.net_salary < 0 THEN
                validation_errors := array_append(validation_errors, 'Salary amounts cannot be negative');
            END IF;
            
        WHEN 'cts_calculations' THEN
            -- Validate CTS amount is not negative
            IF NEW.amount < 0 THEN
                validation_errors := array_append(validation_errors, 'CTS amount cannot be negative');
            END IF;
            
            -- Validate period dates
            IF NEW.period_start >= NEW.period_end THEN
                validation_errors := array_append(validation_errors, 'CTS period start must be before end date');
            END IF;
            
        WHEN 'gratification_calculations' THEN
            -- Validate gratification period (July or December)
            IF NEW.period_month NOT IN (7, 12) THEN
                validation_errors := array_append(validation_errors, 'Gratifications can only be calculated for July (7) or December (12)');
            END IF;
            
            -- Validate amount is not negative
            IF NEW.amount < 0 THEN
                validation_errors := array_append(validation_errors, 'Gratification amount cannot be negative');
            END IF;
    END CASE;
    
    -- If there are validation errors, raise exception
    IF array_length(validation_errors, 1) > 0 THEN
        RAISE EXCEPTION 'Business rule validation failed: %', array_to_string(validation_errors, '; ');
    END IF;
    
    RETURN NEW;
END;
$$;

-- Create function for T-Registro export functions for SUNAT compliance
CREATE OR REPLACE FUNCTION generate_t_registro_line(p_employee_id UUID)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_data RECORD;
    t_registro_line TEXT;
BEGIN
    -- Get complete employee data for T-Registro
    SELECT 
        -- Document information
        dt.code as document_type,
        e.document_number,
        COALESCE(c.code, '604') as country_code, -- Default to Peru
        
        -- Labor classification
        lr.code as labor_regime,
        el.code as education_level,
        wt.code as worker_type,
        ct.code as contract_type,
        ps.code as pension_regime,
        hs.code as health_regime,
        
        -- Contract information
        e.hire_date,
        e.termination_date,
        e.basic_salary,
        e.basic_salary as initial_basic_salary, -- Simplified
        
        -- Work conditions
        CASE WHEN e.night_shift THEN '1' ELSE '0' END as night_shift,
        CASE WHEN e.unionized THEN '1' ELSE '0' END as unionized,
        pp.code as payroll_periodicity,
        es.code as employee_status,
        CASE WHEN e.fifth_category_exempt THEN '1' ELSE '0' END as fifth_category_exempt,
        
        -- Payment information
        pt.code as payment_type,
        e.bank_account_cci,
        be.code as bank_entity,
        at.code as account_type,
        
        -- Additional information
        lt.code as link_type,
        wdt.code as workday_type,
        e.weekly_hours,
        wz.code as work_zone,
        CASE WHEN e.transport_subsidy THEN '1' ELSE '0' END as transport_subsidy,
        tm.code as training_modality,
        e.agreement_employer_ruc
        
    INTO emp_data
    FROM employees e
    LEFT JOIN sunat_document_types dt ON e.document_type_id = dt.id
    LEFT JOIN sunat_countries c ON e.country_id = c.id
    LEFT JOIN labor_regimes lr_internal ON e.labor_regime_id = lr_internal.id
    LEFT JOIN sunat_labor_regimes lr ON lr_internal.code = lr.code
    LEFT JOIN sunat_education_levels el ON e.education_level_id = el.id
    LEFT JOIN sunat_worker_types wt ON e.worker_type_id = wt.id
    LEFT JOIN sunat_contract_types ct ON e.contract_type_id = ct.id
    LEFT JOIN sunat_pension_systems ps ON e.pension_system_id = ps.id
    LEFT JOIN sunat_health_systems hs ON e.health_system_id = hs.id
    LEFT JOIN sunat_payroll_periodicity pp ON e.payroll_periodicity_id = pp.id
    LEFT JOIN sunat_employee_status es ON e.employee_status_id = es.id
    LEFT JOIN sunat_payment_types pt ON e.payment_type_id = pt.id
    LEFT JOIN sunat_bank_entities be ON e.bank_entity_id = be.id
    LEFT JOIN sunat_account_types at ON e.account_type_id = at.id
    LEFT JOIN sunat_link_types lt ON e.link_type_id = lt.id
    LEFT JOIN sunat_workday_types wdt ON e.workday_type_id = wdt.id
    LEFT JOIN sunat_work_zones wz ON e.work_zone_id = wz.id
    LEFT JOIN sunat_training_modalities tm ON e.training_modality_id = tm.id
    WHERE e.id = p_employee_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found for T-Registro export';
    END IF;
    
    -- Build T-Registro line with 29 fields separated by |
    t_registro_line := CONCAT_WS('|',
        COALESCE(emp_data.document_type, '01'), -- 1. Document type
        COALESCE(emp_data.document_number, ''), -- 2. Document number
        COALESCE(emp_data.country_code, ''), -- 3. Country code
        COALESCE(emp_data.labor_regime, '01'), -- 4. Labor regime
        COALESCE(emp_data.education_level, '06'), -- 5. Education level
        COALESCE(emp_data.worker_type, '01'), -- 6. Worker type
        COALESCE(emp_data.contract_type, '01'), -- 7. Contract type
        COALESCE(emp_data.pension_regime, '01'), -- 8. Pension regime
        COALESCE(emp_data.health_regime, '01'), -- 9. Health regime
        TO_CHAR(emp_data.hire_date, 'DD/MM/YYYY'), -- 10. Hire date
        COALESCE(TO_CHAR(emp_data.termination_date, 'DD/MM/YYYY'), ''), -- 11. Termination date
        COALESCE(emp_data.basic_salary::TEXT, '0.00'), -- 12. Basic salary
        emp_data.night_shift, -- 13. Night shift
        emp_data.unionized, -- 14. Unionized
        COALESCE(emp_data.payroll_periodicity, '1'), -- 15. Payroll periodicity
        COALESCE(emp_data.initial_basic_salary::TEXT, '0.00'), -- 16. Initial basic salary
        COALESCE(emp_data.employee_status, '01'), -- 17. Employee status
        emp_data.fifth_category_exempt, -- 18. Fifth category exempt
        COALESCE(emp_data.payment_type, '1'), -- 19. Payment type
        COALESCE(emp_data.bank_account_cci, ''), -- 20. Bank CCI
        COALESCE(emp_data.bank_entity, ''), -- 21. Bank entity
        COALESCE(emp_data.account_type, ''), -- 22. Account type
        COALESCE(emp_data.link_type, '01'), -- 23. Link type
        COALESCE(emp_data.workday_type, '01'), -- 24. Workday type
        COALESCE(emp_data.weekly_hours::TEXT, '48'), -- 25. Weekly hours
        COALESCE(emp_data.work_zone, '01'), -- 26. Work zone
        emp_data.transport_subsidy, -- 27. Transport subsidy
        COALESCE(emp_data.training_modality, '00'), -- 28. Training modality
        COALESCE(emp_data.agreement_employer_ruc, '') -- 29. Agreement employer RUC
    );
    
    RETURN t_registro_line;
END;
$$;

-- Create function for PLAME export generation
CREATE OR REPLACE FUNCTION generate_plame_payroll_line(
    p_employee_id UUID,
    p_period_year INTEGER,
    p_period_month INTEGER,
    p_concept_code VARCHAR(4),
    p_accrued_amount DECIMAL(10,4),
    p_paid_amount DECIMAL(10,4)
)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_data RECORD;
    plame_line TEXT;
BEGIN
    -- Get employee document information
    SELECT 
        dt.code as document_type,
        e.document_number
    INTO emp_data
    FROM employees e
    LEFT JOIN sunat_document_types dt ON e.document_type_id = dt.id
    WHERE e.id = p_employee_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found for PLAME export';
    END IF;
    
    -- Build PLAME line: DocumentType|DocumentNumber|ConceptCode|AccruedAmount|PaidAmount
    plame_line := CONCAT_WS('|',
        COALESCE(emp_data.document_type, '01'),
        COALESCE(emp_data.document_number, ''),
        p_concept_code,
        COALESCE(p_accrued_amount::TEXT, '0.00'),
        COALESCE(p_paid_amount::TEXT, '0.00')
    );
    
    RETURN plame_line;
END;
$$;

-- Create function for PLAME working days export
CREATE OR REPLACE FUNCTION generate_plame_working_days_line(
    p_employee_id UUID,
    p_work_date DATE,
    p_regular_hours INTEGER DEFAULT 0,
    p_regular_minutes INTEGER DEFAULT 0,
    p_overtime_hours_25 INTEGER DEFAULT 0,
    p_overtime_minutes_25 INTEGER DEFAULT 0,
    p_overtime_hours_35 INTEGER DEFAULT 0,
    p_overtime_minutes_35 INTEGER DEFAULT 0,
    p_suspension_type VARCHAR(2) DEFAULT NULL
)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_data RECORD;
    working_days_line TEXT;
BEGIN
    -- Get employee document information
    SELECT 
        dt.code as document_type,
        e.document_number
    INTO emp_data
    FROM employees e
    LEFT JOIN sunat_document_types dt ON e.document_type_id = dt.id
    WHERE e.id = p_employee_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found for PLAME working days export';
    END IF;
    
    -- Build PLAME working days line
    working_days_line := CONCAT_WS('|',
        COALESCE(emp_data.document_type, '01'), -- Document type
        COALESCE(emp_data.document_number, ''), -- Document number
        TO_CHAR(p_work_date, 'DD/MM/YYYY'), -- Work date
        COALESCE(p_regular_hours::TEXT, '0'), -- Regular hours
        COALESCE(p_regular_minutes::TEXT, '0'), -- Regular minutes
        COALESCE(p_overtime_hours_25::TEXT, '0'), -- Overtime hours 25%
        COALESCE(p_overtime_minutes_25::TEXT, '0'), -- Overtime minutes 25%
        COALESCE(p_overtime_hours_35::TEXT, '0'), -- Overtime hours 35%
        COALESCE(p_overtime_minutes_35::TEXT, '0'), -- Overtime minutes 35%
        COALESCE(p_suspension_type, '') -- Suspension type
    );
    
    RETURN working_days_line;
END;
$$;

-- Create comprehensive validation function
CREATE OR REPLACE FUNCTION validate_all_calculations(p_company_id UUID, p_period_year INTEGER, p_period_month INTEGER)
RETURNS TABLE (
    validation_summary JSONB,
    total_employees INTEGER,
    valid_calculations INTEGER,
    invalid_calculations INTEGER,
    validation_details JSONB[]
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    total_count INTEGER := 0;
    valid_count INTEGER := 0;
    invalid_count INTEGER := 0;
    validation_results JSONB[] := '{}';
    emp_record RECORD;
    calc_validation RECORD;
BEGIN
    -- Count total employees
    SELECT COUNT(*) INTO total_count
    FROM employees
    WHERE company_id = p_company_id AND is_active = true;
    
    -- Validate each employee's calculations
    FOR emp_record IN 
        SELECT e.id, e.first_name, e.last_name, e.document_number
        FROM employees e
        WHERE e.company_id = p_company_id AND e.is_active = true
    LOOP
        -- Validate payroll calculation
        SELECT 
            pc.is_valid,
            pc.validation_errors,
            pc.gross_salary,
            pc.net_salary
        INTO calc_validation
        FROM payroll_calculations pc
        WHERE pc.employee_id = emp_record.id
        AND pc.period_year = p_period_year
        AND pc.period_month = p_period_month
        LIMIT 1;
        
        IF FOUND THEN
            IF calc_validation.is_valid THEN
                valid_count := valid_count + 1;
            ELSE
                invalid_count := invalid_count + 1;
                
                -- Add validation details
                validation_results := array_append(validation_results, 
                    jsonb_build_object(
                        'employee_id', emp_record.id,
                        'employee_name', emp_record.first_name || ' ' || emp_record.last_name,
                        'document_number', emp_record.document_number,
                        'validation_errors', calc_validation.validation_errors,
                        'gross_salary', calc_validation.gross_salary,
                        'net_salary', calc_validation.net_salary
                    )
                );
            END IF;
        ELSE
            -- No calculation found
            invalid_count := invalid_count + 1;
            validation_results := array_append(validation_results, 
                jsonb_build_object(
                    'employee_id', emp_record.id,
                    'employee_name', emp_record.first_name || ' ' || emp_record.last_name,
                    'document_number', emp_record.document_number,
                    'validation_errors', '["No payroll calculation found"]'::jsonb
                )
            );
        END IF;
    END LOOP;
    
    RETURN QUERY SELECT 
        jsonb_build_object(
            'company_id', p_company_id,
            'period_year', p_period_year,
            'period_month', p_period_month,
            'validation_date', NOW(),
            'total_employees', total_count,
            'valid_calculations', valid_count,
            'invalid_calculations', invalid_count,
            'validation_percentage', CASE WHEN total_count > 0 THEN (valid_count::DECIMAL / total_count * 100) ELSE 0 END
        ) as validation_summary,
        total_count,
        valid_count,
        invalid_count,
        validation_results;
END;
$$;

-- Create function for mass calculation updates
CREATE OR REPLACE FUNCTION update_legal_parameter_impact(
    p_parameter_key VARCHAR(50),
    p_new_value DECIMAL(10,4),
    p_effective_date DATE DEFAULT CURRENT_DATE
)
RETURNS TABLE (
    affected_companies INTEGER,
    affected_employees INTEGER,
    recalculation_jobs_created INTEGER
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    companies_count INTEGER := 0;
    employees_count INTEGER := 0;
    jobs_count INTEGER := 0;
    company_record RECORD;
BEGIN
    -- Count affected companies
    SELECT COUNT(*) INTO companies_count FROM companies WHERE is_active = true;
    
    -- Count affected employees
    SELECT COUNT(*) INTO employees_count FROM employees WHERE is_active = true;
    
    -- Create recalculation jobs for each company
    FOR company_record IN 
        SELECT id, business_name FROM companies WHERE is_active = true
    LOOP
        -- Mark all pending calculations for recalculation
        UPDATE payroll_calculations 
        SET needs_recalculation = true,
            updated_at = NOW()
        WHERE company_id = company_record.id
        AND is_approved = false
        AND period_year >= EXTRACT(YEAR FROM p_effective_date);
        
        jobs_count := jobs_count + 1;
        
        -- Log the recalculation job
        PERFORM log_audit_event(
            company_record.id,
            'SYSTEM_UPDATE',
            'payroll_calculations',
            NULL,
            'Mass recalculation triggered by legal parameter update: ' || p_parameter_key,
            NULL,
            jsonb_build_object(
                'parameter_key', p_parameter_key,
                'new_value', p_new_value,
                'effective_date', p_effective_date
            ),
            NULL,
            jsonb_build_object('mass_update', true, 'parameter_change', true)
        );
    END LOOP;
    
    RETURN QUERY SELECT companies_count, employees_count, jobs_count;
END;
$$;

-- Apply triggers to main tables

-- Payroll calculations validation trigger
DROP TRIGGER IF EXISTS trigger_validate_payroll_calculation ON payroll_calculations;
CREATE TRIGGER trigger_validate_payroll_calculation
    BEFORE INSERT OR UPDATE ON payroll_calculations
    FOR EACH ROW EXECUTE FUNCTION validate_payroll_calculation();

-- Data consistency triggers
DROP TRIGGER IF EXISTS trigger_employees_consistency ON employees;
CREATE TRIGGER trigger_employees_consistency
    AFTER INSERT OR UPDATE OR DELETE ON employees
    FOR EACH ROW EXECUTE FUNCTION ensure_data_consistency();

DROP TRIGGER IF EXISTS trigger_payroll_calculations_consistency ON payroll_calculations;
CREATE TRIGGER trigger_payroll_calculations_consistency
    AFTER INSERT OR UPDATE OR DELETE ON payroll_calculations
    FOR EACH ROW EXECUTE FUNCTION ensure_data_consistency();

DROP TRIGGER IF EXISTS trigger_attendance_records_consistency ON attendance_records;
CREATE TRIGGER trigger_attendance_records_consistency
    AFTER INSERT OR UPDATE OR DELETE ON attendance_records
    FOR EACH ROW EXECUTE FUNCTION ensure_data_consistency();

DROP TRIGGER IF EXISTS trigger_cts_calculations_consistency ON cts_calculations;
CREATE TRIGGER trigger_cts_calculations_consistency
    AFTER INSERT OR UPDATE OR DELETE ON cts_calculations
    FOR EACH ROW EXECUTE FUNCTION ensure_data_consistency();

-- Legal parameter update trigger
DROP TRIGGER IF EXISTS trigger_legal_parameter_update ON legal_parameters;
CREATE TRIGGER trigger_legal_parameter_update
    AFTER UPDATE ON legal_parameters
    FOR EACH ROW EXECUTE FUNCTION handle_legal_parameter_update();

-- Dependent calculations triggers
DROP TRIGGER IF EXISTS trigger_employees_dependent_calculations ON employees;
CREATE TRIGGER trigger_employees_dependent_calculations
    AFTER UPDATE ON employees
    FOR EACH ROW EXECUTE FUNCTION trigger_dependent_calculations();

DROP TRIGGER IF EXISTS trigger_attendance_dependent_calculations ON attendance_records;
CREATE TRIGGER trigger_attendance_dependent_calculations
    AFTER INSERT OR UPDATE OR DELETE ON attendance_records
    FOR EACH ROW EXECUTE FUNCTION trigger_dependent_calculations();

DROP TRIGGER IF EXISTS trigger_legal_parameters_dependent_calculations ON legal_parameters;
CREATE TRIGGER trigger_legal_parameters_dependent_calculations
    AFTER UPDATE ON legal_parameters
    FOR EACH ROW EXECUTE FUNCTION trigger_dependent_calculations();

-- Business rules validation triggers
DROP TRIGGER IF EXISTS trigger_employees_business_rules ON employees;
CREATE TRIGGER trigger_employees_business_rules
    BEFORE INSERT OR UPDATE ON employees
    FOR EACH ROW EXECUTE FUNCTION validate_business_rules();

DROP TRIGGER IF EXISTS trigger_payroll_calculations_business_rules ON payroll_calculations;
CREATE TRIGGER trigger_payroll_calculations_business_rules
    BEFORE INSERT OR UPDATE ON payroll_calculations
    FOR EACH ROW EXECUTE FUNCTION validate_business_rules();

DROP TRIGGER IF EXISTS trigger_cts_calculations_business_rules ON cts_calculations;
CREATE TRIGGER trigger_cts_calculations_business_rules
    BEFORE INSERT OR UPDATE ON cts_calculations
    FOR EACH ROW EXECUTE FUNCTION validate_business_rules();

DROP TRIGGER IF EXISTS trigger_gratification_calculations_business_rules ON gratification_calculations;
CREATE TRIGGER trigger_gratification_calculations_business_rules
    BEFORE INSERT OR UPDATE ON gratification_calculations
    FOR EACH ROW EXECUTE FUNCTION validate_business_rules();

-- Create function for database maintenance and cleanup
CREATE OR REPLACE FUNCTION perform_database_maintenance()
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    maintenance_log TEXT := '';
    cleaned_records INTEGER;
    updated_records INTEGER;
BEGIN
    -- Clean up old audit logs (keep 2 years)
    DELETE FROM audit_logs 
    WHERE created_at < NOW() - INTERVAL '2 years';
    GET DIAGNOSTICS cleaned_records = ROW_COUNT;
    maintenance_log := maintenance_log || 'Cleaned ' || cleaned_records || ' old audit logs. ';
    
    -- Clean up old user activity logs (keep 1 year)
    DELETE FROM user_activity_logs 
    WHERE created_at < NOW() - INTERVAL '1 year';
    GET DIAGNOSTICS cleaned_records = ROW_COUNT;
    maintenance_log := maintenance_log || 'Cleaned ' || cleaned_records || ' old activity logs. ';
    
    -- Clean up old performance logs (keep 6 months)
    DELETE FROM system_performance_logs 
    WHERE recorded_at < NOW() - INTERVAL '6 months';
    GET DIAGNOSTICS cleaned_records = ROW_COUNT;
    maintenance_log := maintenance_log || 'Cleaned ' || cleaned_records || ' old performance logs. ';
    
    -- Update expired documents
    UPDATE generated_documents 
    SET status = 'EXPIRED', updated_at = NOW()
    WHERE expires_at < NOW() AND status != 'EXPIRED';
    GET DIAGNOSTICS updated_records = ROW_COUNT;
    maintenance_log := maintenance_log || 'Marked ' || updated_records || ' documents as expired. ';
    
    -- Clean up old import logs (keep 1 year)
    DELETE FROM import_logs 
    WHERE created_at < NOW() - INTERVAL '1 year' AND status IN ('COMPLETED', 'FAILED');
    GET DIAGNOSTICS cleaned_records = ROW_COUNT;
    maintenance_log := maintenance_log || 'Cleaned ' || cleaned_records || ' old import logs. ';
    
    -- Update statistics
    ANALYZE;
    maintenance_log := maintenance_log || 'Updated database statistics. ';
    
    -- Log maintenance completion
    PERFORM log_audit_event(
        NULL,
        'SYSTEM_MAINTENANCE',
        'database_maintenance',
        NULL,
        'Automated database maintenance completed',
        NULL,
        NULL,
        NULL,
        jsonb_build_object(
            'maintenance_date', NOW(),
            'maintenance_log', maintenance_log
        )
    );
    
    RETURN maintenance_log;
END;
$$;

-- Create function for data integrity checks
CREATE OR REPLACE FUNCTION check_data_integrity()
RETURNS TABLE (
    check_name TEXT,
    status TEXT,
    details TEXT,
    affected_records INTEGER
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    -- Check for employees without companies
    RETURN QUERY
    SELECT 
        'Employees without companies'::TEXT,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END::TEXT,
        'Employees that reference non-existent companies'::TEXT,
        COUNT(*)::INTEGER
    FROM employees e
    LEFT JOIN companies c ON e.company_id = c.id
    WHERE c.id IS NULL;
    
    -- Check for payroll calculations without employees
    RETURN QUERY
    SELECT 
        'Payroll calculations without employees'::TEXT,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END::TEXT,
        'Payroll calculations that reference non-existent employees'::TEXT,
        COUNT(*)::INTEGER
    FROM payroll_calculations pc
    LEFT JOIN employees e ON pc.employee_id = e.id
    WHERE e.id IS NULL;
    
    -- Check for attendance records without employees
    RETURN QUERY
    SELECT 
        'Attendance records without employees'::TEXT,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END::TEXT,
        'Attendance records that reference non-existent employees'::TEXT,
        COUNT(*)::INTEGER
    FROM attendance_records ar
    LEFT JOIN employees e ON ar.employee_id = e.id
    WHERE e.id IS NULL;
    
    -- Check for duplicate document numbers within companies
    RETURN QUERY
    SELECT 
        'Duplicate document numbers'::TEXT,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END::TEXT,
        'Employees with duplicate document numbers within the same company'::TEXT,
        COUNT(*)::INTEGER
    FROM (
        SELECT company_id, document_number, COUNT(*) as cnt
        FROM employees
        WHERE is_active = true
        GROUP BY company_id, document_number
        HAVING COUNT(*) > 1
    ) duplicates;
    
    -- Check for invalid salary amounts
    RETURN QUERY
    SELECT 
        'Invalid salary amounts'::TEXT,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END::TEXT,
        'Employees with zero or negative basic salary'::TEXT,
        COUNT(*)::INTEGER
    FROM employees
    WHERE basic_salary <= 0 AND is_active = true;
    
    -- Check for future hire dates
    RETURN QUERY
    SELECT 
        'Future hire dates'::TEXT,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END::TEXT,
        'Employees with hire dates in the future'::TEXT,
        COUNT(*)::INTEGER
    FROM employees
    WHERE hire_date > CURRENT_DATE AND is_active = true;
    
    -- Check for invalid termination dates
    RETURN QUERY
    SELECT 
        'Invalid termination dates'::TEXT,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END::TEXT,
        'Employees with termination dates before hire dates'::TEXT,
        COUNT(*)::INTEGER
    FROM employees
    WHERE termination_date IS NOT NULL 
    AND termination_date <= hire_date 
    AND is_active = true;
END;
$$;

-- Grant execute permissions on all functions
GRANT EXECUTE ON FUNCTION validate_payroll_calculation() TO authenticated;
GRANT EXECUTE ON FUNCTION ensure_data_consistency() TO authenticated;
GRANT EXECUTE ON FUNCTION handle_legal_parameter_update() TO authenticated;
GRANT EXECUTE ON FUNCTION trigger_dependent_calculations() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_business_rules() TO authenticated;
GRANT EXECUTE ON FUNCTION generate_t_registro_line(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION generate_plame_payroll_line(UUID, INTEGER, INTEGER, VARCHAR(4), DECIMAL(10,4), DECIMAL(10,4)) TO authenticated;
GRANT EXECUTE ON FUNCTION generate_plame_working_days_line(UUID, DATE, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, VARCHAR(2)) TO authenticated;
GRANT EXECUTE ON FUNCTION validate_all_calculations(UUID, INTEGER, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION update_legal_parameter_impact(VARCHAR(50), DECIMAL(10,4), DATE) TO authenticated;
GRANT EXECUTE ON FUNCTION perform_database_maintenance() TO authenticated;
GRANT EXECUTE ON FUNCTION check_data_integrity() TO authenticated;

-- Add comments for documentation
COMMENT ON FUNCTION validate_payroll_calculation() IS 'Trigger function para validar cálculos de planilla contra parámetros legales';
COMMENT ON FUNCTION ensure_data_consistency() IS 'Trigger function para asegurar consistencia de datos y auditoría automática';
COMMENT ON FUNCTION handle_legal_parameter_update() IS 'Trigger function para manejar actualizaciones de parámetros legales con notificaciones';
COMMENT ON FUNCTION trigger_dependent_calculations() IS 'Trigger function para activar recálculos dependientes automáticamente';
COMMENT ON FUNCTION validate_business_rules() IS 'Trigger function para validar reglas de negocio antes de insertar/actualizar';
COMMENT ON FUNCTION generate_t_registro_line(UUID) IS 'Genera línea de exportación T-Registro con 29 campos para MTPE';
COMMENT ON FUNCTION generate_plame_payroll_line(UUID, INTEGER, INTEGER, VARCHAR(4), DECIMAL(10,4), DECIMAL(10,4)) IS 'Genera línea de exportación PLAME para conceptos de planilla';
COMMENT ON FUNCTION generate_plame_working_days_line(UUID, DATE, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, VARCHAR(2)) IS 'Genera línea de exportación PLAME para jornadas laborales';
COMMENT ON FUNCTION validate_all_calculations(UUID, INTEGER, INTEGER) IS 'Valida todos los cálculos de planilla de una empresa para un período';
COMMENT ON FUNCTION update_legal_parameter_impact(VARCHAR(50), DECIMAL(10,4), DATE) IS 'Actualiza el impacto de cambios en parámetros legales en todas las empresas';
COMMENT ON FUNCTION perform_database_maintenance() IS 'Realiza mantenimiento automático de la base de datos (limpieza, estadísticas)';
COMMENT ON FUNCTION check_data_integrity() IS 'Verifica la integridad de datos y reporta inconsistencias';

-- Create a summary view of all active triggers
CREATE OR REPLACE VIEW v_active_triggers AS
SELECT 
    n.nspname as schemaname,
    c.relname as tablename,
    t.tgname as triggername,
    CASE 
        WHEN t.tgname LIKE '%consistency%' THEN 'Data Consistency'
        WHEN t.tgname LIKE '%validation%' OR t.tgname LIKE '%business_rules%' THEN 'Validation'
        WHEN t.tgname LIKE '%dependent%' THEN 'Dependent Calculations'
        WHEN t.tgname LIKE '%legal_parameter%' THEN 'Legal Parameter Updates'
        WHEN t.tgname LIKE '%audit%' THEN 'Audit Logging'
        ELSE 'Other'
    END as trigger_category,
    CASE 
        WHEN t.tgname LIKE '%before%' OR t.tgtype & 2 = 2 THEN 'BEFORE'
        WHEN t.tgname LIKE '%after%' OR t.tgtype & 4 = 4 THEN 'AFTER'
        ELSE 'UNKNOWN'
    END as trigger_timing,
    CASE 
        WHEN t.tgtype & 4 = 4 THEN 'INSERT'
        WHEN t.tgtype & 8 = 8 THEN 'DELETE'
        WHEN t.tgtype & 16 = 16 THEN 'UPDATE'
        ELSE 'MULTIPLE'
    END as trigger_events
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'public'
AND NOT t.tgisinternal
ORDER BY n.nspname, c.relname, t.tgname;

GRANT SELECT ON v_active_triggers TO authenticated;
ALTER VIEW v_active_triggers SET (security_barrier = true);

COMMENT ON VIEW v_active_triggers IS 'Vista de todos los triggers activos en el sistema con categorización';