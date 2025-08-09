-- Create attendance and suspension management tables for Sistema de Planillas Peru
-- Migration: 20250103000000_create_attendance_and_suspension_tables.sql
-- Task: 11.3 Create attendance and suspension management tables
-- References: SUNAT Tabla 21 - Tipos de Suspensión

-- Create suspension types table (SUNAT Tabla 21)
CREATE TABLE IF NOT EXISTS suspension_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description TEXT NOT NULL,
    abbreviated_description VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('PERFECT', 'IMPERFECT')),
    is_subsidized BOOLEAN NOT NULL DEFAULT false,
    category VARCHAR(2) NOT NULL CHECK (category IN ('SP', 'SI')), -- S.P. (Sin Pago) o S.I. (Subsidiado)
    affects_payroll BOOLEAN NOT NULL DEFAULT true,
    legal_reference TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Check constraint for valid codes (01-35)
    CONSTRAINT suspension_types_code_check CHECK (code ~ '^[0-3][0-9]$' AND code::INTEGER BETWEEN 1 AND 35)
);

-- Create attendance status enum
CREATE TYPE attendance_status AS ENUM (
    'PRESENT',
    'ABSENT', 
    'LATE',
    'PERMISSION',
    'VACATION',
    'SICK_LEAVE',
    'SUSPENSION',
    'HOLIDAY',
    'REST_DAY'
);

-- Create attendance records table
CREATE TABLE IF NOT EXISTS attendance_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    attendance_date DATE NOT NULL,
    status attendance_status NOT NULL DEFAULT 'PRESENT',
    suspension_type_id UUID REFERENCES suspension_types(id),
    
    -- Time tracking
    check_in_time TIME,
    check_out_time TIME,
    scheduled_start_time TIME DEFAULT '08:00:00',
    scheduled_end_time TIME DEFAULT '17:00:00',
    
    -- Calculated fields
    worked_hours DECIMAL(4,2) DEFAULT 0.00,
    ordinary_hours DECIMAL(4,2) DEFAULT 0.00,
    overtime_hours DECIMAL(4,2) DEFAULT 0.00,
    ordinary_minutes INTEGER DEFAULT 0 CHECK (ordinary_minutes >= 0 AND ordinary_minutes <= 59),
    overtime_minutes INTEGER DEFAULT 0 CHECK (overtime_minutes >= 0 AND overtime_minutes <= 59),
    
    -- Late tracking
    late_minutes INTEGER DEFAULT 0 CHECK (late_minutes >= 0),
    
    -- Additional information
    notes TEXT,
    is_holiday BOOLEAN DEFAULT false,
    is_rest_day BOOLEAN DEFAULT false,
    
    -- System fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(company_id, employee_id, attendance_date),
    
    -- Business rules constraints
    CONSTRAINT attendance_records_suspension_required CHECK (
        status != 'SUSPENSION' OR suspension_type_id IS NOT NULL
    ),
    CONSTRAINT attendance_records_time_logic CHECK (
        check_out_time IS NULL OR check_in_time IS NULL OR check_out_time >= check_in_time
    ),
    CONSTRAINT attendance_records_hours_limit CHECK (
        worked_hours <= 24.00 AND ordinary_hours <= 8.00 AND overtime_hours <= 16.00
    )
);

-- Create attendance summaries table for monthly calculations
CREATE TABLE IF NOT EXISTS attendance_summaries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    year INTEGER NOT NULL CHECK (year >= 2020 AND year <= 2050),
    month INTEGER NOT NULL CHECK (month >= 1 AND month <= 12),
    
    -- Days summary
    total_days INTEGER NOT NULL DEFAULT 0,
    present_days INTEGER NOT NULL DEFAULT 0,
    absent_days INTEGER NOT NULL DEFAULT 0,
    late_days INTEGER NOT NULL DEFAULT 0,
    vacation_days INTEGER NOT NULL DEFAULT 0,
    sick_leave_days INTEGER NOT NULL DEFAULT 0,
    suspension_days INTEGER NOT NULL DEFAULT 0,
    holiday_days INTEGER NOT NULL DEFAULT 0,
    rest_days INTEGER NOT NULL DEFAULT 0,
    
    -- Suspension breakdown
    perfect_suspension_days INTEGER NOT NULL DEFAULT 0, -- Sin pago
    imperfect_suspension_days INTEGER NOT NULL DEFAULT 0, -- Subsidiado
    non_subsidized_suspension_days INTEGER NOT NULL DEFAULT 0,
    subsidized_suspension_days INTEGER NOT NULL DEFAULT 0,
    
    -- Hours summary
    total_worked_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    total_ordinary_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    total_overtime_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    total_late_minutes INTEGER NOT NULL DEFAULT 0,
    
    -- Effective worked days (for salary calculations)
    effective_worked_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    
    -- Deductions
    absence_deduction_amount DECIMAL(10,2) DEFAULT 0.00,
    late_deduction_amount DECIMAL(10,2) DEFAULT 0.00,
    
    -- System fields
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(company_id, employee_id, year, month)
);

-- Create working day records table for PLAME export (Estructura 14)
CREATE TABLE IF NOT EXISTS working_day_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    year INTEGER NOT NULL CHECK (year >= 2020 AND year <= 2050),
    month INTEGER NOT NULL CHECK (month >= 1 AND month <= 12),
    
    -- Employee identification for PLAME
    document_type_code VARCHAR(2) NOT NULL,
    document_number VARCHAR(15) NOT NULL,
    
    -- Working hours (PLAME limits: max 360 hours, 59 minutes)
    ordinary_hours INTEGER NOT NULL DEFAULT 0 CHECK (ordinary_hours >= 0 AND ordinary_hours <= 360),
    ordinary_minutes INTEGER NOT NULL DEFAULT 0 CHECK (ordinary_minutes >= 0 AND ordinary_minutes <= 59),
    overtime_hours INTEGER NOT NULL DEFAULT 0 CHECK (overtime_hours >= 0 AND overtime_hours <= 360),
    overtime_minutes INTEGER NOT NULL DEFAULT 0 CHECK (overtime_minutes >= 0 AND overtime_minutes <= 59),
    
    -- System fields
    generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(company_id, employee_id, year, month)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_suspension_types_code ON suspension_types(code);
CREATE INDEX IF NOT EXISTS idx_suspension_types_type ON suspension_types(type);
CREATE INDEX IF NOT EXISTS idx_suspension_types_category ON suspension_types(category);
CREATE INDEX IF NOT EXISTS idx_suspension_types_active ON suspension_types(is_active);

CREATE INDEX IF NOT EXISTS idx_attendance_records_company_id ON attendance_records(company_id);
CREATE INDEX IF NOT EXISTS idx_attendance_records_employee_id ON attendance_records(employee_id);
CREATE INDEX IF NOT EXISTS idx_attendance_records_date ON attendance_records(attendance_date);
CREATE INDEX IF NOT EXISTS idx_attendance_records_status ON attendance_records(status);
CREATE INDEX IF NOT EXISTS idx_attendance_records_suspension_type ON attendance_records(suspension_type_id);
CREATE INDEX IF NOT EXISTS idx_attendance_records_company_employee_date ON attendance_records(company_id, employee_id, attendance_date);
CREATE INDEX IF NOT EXISTS idx_attendance_records_date_range ON attendance_records(company_id, attendance_date);
CREATE INDEX IF NOT EXISTS idx_attendance_records_employee_month ON attendance_records(employee_id, EXTRACT(YEAR FROM attendance_date), EXTRACT(MONTH FROM attendance_date));
CREATE INDEX IF NOT EXISTS idx_attendance_records_status_date ON attendance_records(status, attendance_date) WHERE status IN ('SUSPENSION', 'VACATION', 'SICK_LEAVE');

CREATE INDEX IF NOT EXISTS idx_attendance_summaries_company_id ON attendance_summaries(company_id);
CREATE INDEX IF NOT EXISTS idx_attendance_summaries_employee_id ON attendance_summaries(employee_id);
CREATE INDEX IF NOT EXISTS idx_attendance_summaries_year_month ON attendance_summaries(year, month);
CREATE INDEX IF NOT EXISTS idx_attendance_summaries_company_period ON attendance_summaries(company_id, year, month);

CREATE INDEX IF NOT EXISTS idx_working_day_records_company_id ON working_day_records(company_id);
CREATE INDEX IF NOT EXISTS idx_working_day_records_employee_id ON working_day_records(employee_id);
CREATE INDEX IF NOT EXISTS idx_working_day_records_period ON working_day_records(year, month);
CREATE INDEX IF NOT EXISTS idx_working_day_records_document ON working_day_records(document_type_code, document_number);

-- Enable Row Level Security (RLS)
ALTER TABLE suspension_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_summaries ENABLE ROW LEVEL SECURITY;
ALTER TABLE working_day_records ENABLE ROW LEVEL SECURITY;

-- RLS Policies for suspension_types (read-only catalog)
CREATE POLICY "Authenticated users can view suspension types" ON suspension_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage suspension types" ON suspension_types
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- RLS Policies for attendance_records (company isolation with standardized permissions)
CREATE POLICY "Users can view attendance for their companies" ON attendance_records
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "HR staff can create attendance for their companies" ON attendance_records
    FOR INSERT WITH CHECK (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
        )
        AND created_by = auth.uid()
    );

CREATE POLICY "HR staff can update attendance for their companies" ON attendance_records
    FOR UPDATE USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
        )
    );

CREATE POLICY "HR managers can delete attendance for their companies" ON attendance_records
    FOR DELETE USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- RLS Policies for attendance_summaries (standardized permissions)
CREATE POLICY "Users can view attendance summaries for their companies" ON attendance_summaries
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "HR managers can manage attendance summaries" ON attendance_summaries
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- RLS Policies for working_day_records (standardized permissions)
CREATE POLICY "Users can view working day records for their companies" ON working_day_records
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "HR managers can manage working day records" ON working_day_records
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- Create triggers for updated_at columns
CREATE TRIGGER update_attendance_records_updated_at 
    BEFORE UPDATE ON attendance_records 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_attendance_summaries_updated_at 
    BEFORE UPDATE ON attendance_summaries 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert all 35 suspension types from SUNAT Tabla 21
INSERT INTO suspension_types (code, description, abbreviated_description, type, is_subsidized, category, legal_reference) VALUES
('01', 'Licencia sindical', 'Lic. sindical', 'IMPERFECT', true, 'SI', 'D.S. 010-2003-TR'),
('02', 'Licencia por paternidad', 'Lic. paternidad', 'IMPERFECT', true, 'SI', 'Ley 29409'),
('03', 'Licencia por adopción', 'Lic. adopción', 'IMPERFECT', true, 'SI', 'Ley 27409'),
('04', 'Licencia por fallecimiento de padres, cónyuge o hijos', 'Lic. fallecimiento', 'IMPERFECT', true, 'SI', 'D.S. 001-97-TR'),
('05', 'Licencia por enfermedad grave del cónyuge, padres o hijos', 'Lic. enf. familiar', 'IMPERFECT', true, 'SI', 'D.S. 001-97-TR'),
('06', 'Licencia por siniestro', 'Lic. siniestro', 'IMPERFECT', true, 'SI', 'D.S. 001-97-TR'),
('07', 'Licencia por citación judicial', 'Lic. judicial', 'IMPERFECT', true, 'SI', 'D.S. 001-97-TR'),
('08', 'Licencia por función edil', 'Lic. edil', 'IMPERFECT', true, 'SI', 'Ley 27972'),
('09', 'Licencia por motivos particulares', 'Lic. particulares', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('10', 'Licencia por enfermedad', 'Lic. enfermedad', 'IMPERFECT', true, 'SI', 'D.S. 009-97-SA'),
('11', 'Licencia por accidente de trabajo', 'Lic. acc. trabajo', 'IMPERFECT', true, 'SI', 'D.S. 009-97-SA'),
('12', 'Licencia por enfermedad profesional', 'Lic. enf. profesional', 'IMPERFECT', true, 'SI', 'D.S. 009-97-SA'),
('13', 'Licencia pre natal', 'Lic. pre natal', 'IMPERFECT', true, 'SI', 'Ley 26644'),
('14', 'Licencia post natal', 'Lic. post natal', 'IMPERFECT', true, 'SI', 'Ley 26644'),
('15', 'Descanso por lactancia', 'Desc. lactancia', 'IMPERFECT', true, 'SI', 'Ley 27240'),
('16', 'Suspensión disciplinaria', 'Susp. disciplinaria', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('17', 'Suspensión por investigación policial', 'Susp. investigación', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('18', 'Suspensión por detención', 'Susp. detención', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('19', 'Suspensión por inhabilitación administrativa o judicial', 'Susp. inhabilitación', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('20', 'Suspensión por caso fortuito o fuerza mayor', 'Susp. fuerza mayor', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('21', 'Suspensión por falta grave', 'Susp. falta grave', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('22', 'Suspensión económica, técnica, estructural o análogas', 'Susp. económica', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('23', 'Suspensión por cierre temporal del centro de trabajo', 'Susp. cierre temporal', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('24', 'Suspensión por autorización del empleador (sin goce de remuneraciones)', 'Susp. autorizada', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('25', 'Suspensión por sanción disciplinaria de cese temporal', 'Susp. cese temporal', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('26', 'Suspensión por medida preventiva de cese temporal', 'Susp. preventiva', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('27', 'Suspensión por caso fortuito o fuerza mayor que impida la asistencia al centro de trabajo', 'Susp. impedimento', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('28', 'Suspensión por huelga', 'Susp. huelga', 'PERFECT', false, 'SP', 'D.S. 010-2003-TR'),
('29', 'Suspensión por vacaciones colectivas', 'Susp. vac. colectivas', 'PERFECT', false, 'SP', 'D.S. 001-97-TR'),
('30', 'Suspensión por licencia compensatoria por sobretiempo', 'Susp. comp. sobretiempo', 'IMPERFECT', true, 'SI', 'D.S. 001-97-TR'),
('31', 'Suspensión por descanso vacacional', 'Susp. vacaciones', 'IMPERFECT', true, 'SI', 'D.S. 001-97-TR'),
('32', 'Suspensión por compensación de horas de trabajo', 'Susp. comp. horas', 'IMPERFECT', true, 'SI', 'D.S. 001-97-TR'),
('33', 'Suspensión por permiso por lactancia materna', 'Susp. lactancia', 'IMPERFECT', true, 'SI', 'Ley 27240'),
('34', 'Suspensión por licencia por violencia familiar', 'Susp. violencia familiar', 'IMPERFECT', true, 'SI', 'Ley 30364'),
('35', 'Suspensión por otras causas justificadas previstas en normas legales', 'Susp. otras causas', 'PERFECT', false, 'SP', 'Normas específicas')
ON CONFLICT (code) DO NOTHING;

-- Create helper functions

-- Function to calculate worked hours from check-in/check-out times
CREATE OR REPLACE FUNCTION calculate_worked_hours(
    check_in TIME,
    check_out TIME,
    scheduled_start TIME DEFAULT '08:00:00',
    scheduled_end TIME DEFAULT '17:00:00'
)
RETURNS TABLE (
    worked_hours DECIMAL(4,2),
    ordinary_hours DECIMAL(4,2),
    overtime_hours DECIMAL(4,2),
    ordinary_minutes INTEGER,
    overtime_minutes INTEGER
) AS $$
DECLARE
    total_minutes INTEGER;
    ordinary_total_minutes INTEGER;
    overtime_total_minutes INTEGER;
    scheduled_minutes INTEGER;
BEGIN
    -- If no check-in or check-out, return zeros
    IF check_in IS NULL OR check_out IS NULL THEN
        RETURN QUERY SELECT 0.00::DECIMAL(4,2), 0.00::DECIMAL(4,2), 0.00::DECIMAL(4,2), 0, 0;
        RETURN;
    END IF;
    
    -- Calculate total worked minutes
    total_minutes := EXTRACT(EPOCH FROM (check_out - check_in)) / 60;
    
    -- Calculate scheduled work minutes (typically 8 hours = 480 minutes)
    scheduled_minutes := EXTRACT(EPOCH FROM (scheduled_end - scheduled_start)) / 60;
    
    -- Calculate ordinary and overtime
    IF total_minutes <= scheduled_minutes THEN
        ordinary_total_minutes := total_minutes;
        overtime_total_minutes := 0;
    ELSE
        ordinary_total_minutes := scheduled_minutes;
        overtime_total_minutes := total_minutes - scheduled_minutes;
    END IF;
    
    RETURN QUERY SELECT 
        (total_minutes / 60.0)::DECIMAL(4,2) as worked_hours,
        (ordinary_total_minutes / 60.0)::DECIMAL(4,2) as ordinary_hours,
        (overtime_total_minutes / 60.0)::DECIMAL(4,2) as overtime_hours,
        ordinary_total_minutes % 60 as ordinary_minutes,
        overtime_total_minutes % 60 as overtime_minutes;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate absence deductions
CREATE OR REPLACE FUNCTION calculate_absence_deductions(
    employee_uuid UUID,
    year_param INTEGER,
    month_param INTEGER
)
RETURNS DECIMAL(10,2) AS $$
DECLARE
    basic_salary DECIMAL(10,2);
    absent_days INTEGER;
    perfect_suspension_days INTEGER;
    days_in_month INTEGER;
    daily_salary DECIMAL(10,2);
    total_deduction DECIMAL(10,2);
BEGIN
    -- Get employee basic salary
    SELECT e.basic_salary INTO basic_salary
    FROM employees e
    WHERE e.id = employee_uuid;
    
    -- Get absence data
    SELECT 
        COALESCE(absent_days, 0) + COALESCE(perfect_suspension_days, 0),
        COALESCE(perfect_suspension_days, 0)
    INTO absent_days, perfect_suspension_days
    FROM attendance_summaries
    WHERE employee_id = employee_uuid 
    AND year = year_param 
    AND month = month_param;
    
    -- Get days in month
    days_in_month := EXTRACT(DAY FROM (DATE_TRUNC('month', MAKE_DATE(year_param, month_param, 1)) + INTERVAL '1 month - 1 day'));
    
    -- Calculate daily salary (monthly salary / 30 days as per Peruvian law)
    daily_salary := basic_salary / 30.0;
    
    -- Calculate total deduction
    total_deduction := daily_salary * (absent_days + perfect_suspension_days);
    
    RETURN COALESCE(total_deduction, 0.00);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to generate attendance summary for a month
CREATE OR REPLACE FUNCTION generate_attendance_summary(
    employee_uuid UUID,
    year_param INTEGER,
    month_param INTEGER
)
RETURNS UUID AS $$
DECLARE
    company_uuid UUID;
    summary_id UUID;
    start_date DATE;
    end_date DATE;
    
    -- Counters
    total_days INTEGER;
    present_count INTEGER := 0;
    absent_count INTEGER := 0;
    late_count INTEGER := 0;
    vacation_count INTEGER := 0;
    sick_leave_count INTEGER := 0;
    suspension_count INTEGER := 0;
    holiday_count INTEGER := 0;
    rest_count INTEGER := 0;
    perfect_suspension_count INTEGER := 0;
    imperfect_suspension_count INTEGER := 0;
    non_subsidized_count INTEGER := 0;
    subsidized_count INTEGER := 0;
    
    -- Hours
    total_worked DECIMAL(6,2) := 0.00;
    total_ordinary DECIMAL(6,2) := 0.00;
    total_overtime DECIMAL(6,2) := 0.00;
    total_late INTEGER := 0;
    
    -- Effective worked days
    effective_days DECIMAL(4,2) := 0.00;
    
    -- Deductions
    absence_deduction DECIMAL(10,2);
    late_deduction DECIMAL(10,2) := 0.00;
BEGIN
    -- Get company ID
    SELECT company_id INTO company_uuid FROM employees WHERE id = employee_uuid;
    
    -- Calculate date range
    start_date := MAKE_DATE(year_param, month_param, 1);
    end_date := (DATE_TRUNC('month', start_date) + INTERVAL '1 month - 1 day')::DATE;
    total_days := EXTRACT(DAY FROM end_date);
    
    -- Count attendance records
    SELECT 
        COUNT(CASE WHEN status = 'PRESENT' THEN 1 END),
        COUNT(CASE WHEN status = 'ABSENT' THEN 1 END),
        COUNT(CASE WHEN status = 'LATE' THEN 1 END),
        COUNT(CASE WHEN status = 'VACATION' THEN 1 END),
        COUNT(CASE WHEN status = 'SICK_LEAVE' THEN 1 END),
        COUNT(CASE WHEN status = 'SUSPENSION' THEN 1 END),
        COUNT(CASE WHEN status = 'HOLIDAY' THEN 1 END),
        COUNT(CASE WHEN status = 'REST_DAY' THEN 1 END),
        COALESCE(SUM(worked_hours), 0),
        COALESCE(SUM(ordinary_hours), 0),
        COALESCE(SUM(overtime_hours), 0),
        COALESCE(SUM(late_minutes), 0)
    INTO 
        present_count, absent_count, late_count, vacation_count,
        sick_leave_count, suspension_count, holiday_count, rest_count,
        total_worked, total_ordinary, total_overtime, total_late
    FROM attendance_records ar
    WHERE ar.employee_id = employee_uuid
    AND ar.attendance_date BETWEEN start_date AND end_date;
    
    -- Count suspension types
    SELECT 
        COUNT(CASE WHEN st.type = 'PERFECT' THEN 1 END),
        COUNT(CASE WHEN st.type = 'IMPERFECT' THEN 1 END),
        COUNT(CASE WHEN st.is_subsidized = false THEN 1 END),
        COUNT(CASE WHEN st.is_subsidized = true THEN 1 END)
    INTO perfect_suspension_count, imperfect_suspension_count, non_subsidized_count, subsidized_count
    FROM attendance_records ar
    INNER JOIN suspension_types st ON st.id = ar.suspension_type_id
    WHERE ar.employee_id = employee_uuid
    AND ar.attendance_date BETWEEN start_date AND end_date
    AND ar.status = 'SUSPENSION';
    
    -- Calculate effective worked days (present + imperfect suspensions)
    effective_days := present_count + imperfect_suspension_count;
    
    -- Calculate deductions
    absence_deduction := calculate_absence_deductions(employee_uuid, year_param, month_param);
    
    -- Insert or update summary
    INSERT INTO attendance_summaries (
        company_id, employee_id, year, month,
        total_days, present_days, absent_days, late_days,
        vacation_days, sick_leave_days, suspension_days,
        holiday_days, rest_days,
        perfect_suspension_days, imperfect_suspension_days,
        non_subsidized_suspension_days, subsidized_suspension_days,
        total_worked_hours, total_ordinary_hours, total_overtime_hours,
        total_late_minutes, effective_worked_days,
        absence_deduction_amount, late_deduction_amount
    ) VALUES (
        company_uuid, employee_uuid, year_param, month_param,
        total_days, present_count, absent_count, late_count,
        vacation_count, sick_leave_count, suspension_count,
        holiday_count, rest_count,
        perfect_suspension_count, imperfect_suspension_count,
        non_subsidized_count, subsidized_count,
        total_worked, total_ordinary, total_overtime,
        total_late, effective_days,
        absence_deduction, late_deduction
    )
    ON CONFLICT (company_id, employee_id, year, month)
    DO UPDATE SET
        total_days = EXCLUDED.total_days,
        present_days = EXCLUDED.present_days,
        absent_days = EXCLUDED.absent_days,
        late_days = EXCLUDED.late_days,
        vacation_days = EXCLUDED.vacation_days,
        sick_leave_days = EXCLUDED.sick_leave_days,
        suspension_days = EXCLUDED.suspension_days,
        holiday_days = EXCLUDED.holiday_days,
        rest_days = EXCLUDED.rest_days,
        perfect_suspension_days = EXCLUDED.perfect_suspension_days,
        imperfect_suspension_days = EXCLUDED.imperfect_suspension_days,
        non_subsidized_suspension_days = EXCLUDED.non_subsidized_suspension_days,
        subsidized_suspension_days = EXCLUDED.subsidized_suspension_days,
        total_worked_hours = EXCLUDED.total_worked_hours,
        total_ordinary_hours = EXCLUDED.total_ordinary_hours,
        total_overtime_hours = EXCLUDED.total_overtime_hours,
        total_late_minutes = EXCLUDED.total_late_minutes,
        effective_worked_days = EXCLUDED.effective_worked_days,
        absence_deduction_amount = EXCLUDED.absence_deduction_amount,
        late_deduction_amount = EXCLUDED.late_deduction_amount,
        calculated_at = NOW(),
        updated_at = NOW()
    RETURNING id INTO summary_id;
    
    RETURN summary_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to generate working day record for PLAME export
CREATE OR REPLACE FUNCTION generate_working_day_record(
    employee_uuid UUID,
    year_param INTEGER,
    month_param INTEGER
)
RETURNS UUID AS $$
DECLARE
    company_uuid UUID;
    doc_type_code VARCHAR(2);
    doc_number VARCHAR(15);
    total_ordinary_hours INTEGER := 0;
    total_ordinary_minutes INTEGER := 0;
    total_overtime_hours INTEGER := 0;
    total_overtime_minutes INTEGER := 0;
    record_id UUID;
BEGIN
    -- Get employee data
    SELECT 
        e.company_id,
        dt.code,
        e.document_number
    INTO company_uuid, doc_type_code, doc_number
    FROM employees e
    INNER JOIN sunat_document_types dt ON dt.id = e.document_type_id
    WHERE e.id = employee_uuid;
    
    -- Calculate total hours from attendance summary
    SELECT 
        FLOOR(COALESCE(total_ordinary_hours, 0))::INTEGER,
        ((COALESCE(total_ordinary_hours, 0) - FLOOR(COALESCE(total_ordinary_hours, 0))) * 60)::INTEGER,
        FLOOR(COALESCE(total_overtime_hours, 0))::INTEGER,
        ((COALESCE(total_overtime_hours, 0) - FLOOR(COALESCE(total_overtime_hours, 0))) * 60)::INTEGER
    INTO total_ordinary_hours, total_ordinary_minutes, total_overtime_hours, total_overtime_minutes
    FROM attendance_summaries
    WHERE employee_id = employee_uuid
    AND year = year_param
    AND month = month_param;
    
    -- Ensure PLAME limits (max 360 hours, 59 minutes)
    total_ordinary_hours := LEAST(total_ordinary_hours, 360);
    total_ordinary_minutes := LEAST(total_ordinary_minutes, 59);
    total_overtime_hours := LEAST(total_overtime_hours, 360);
    total_overtime_minutes := LEAST(total_overtime_minutes, 59);
    
    -- Insert or update working day record
    INSERT INTO working_day_records (
        company_id, employee_id, year, month,
        document_type_code, document_number,
        ordinary_hours, ordinary_minutes,
        overtime_hours, overtime_minutes
    ) VALUES (
        company_uuid, employee_uuid, year_param, month_param,
        doc_type_code, doc_number,
        total_ordinary_hours, total_ordinary_minutes,
        total_overtime_hours, total_overtime_minutes
    )
    ON CONFLICT (company_id, employee_id, year, month)
    DO UPDATE SET
        document_type_code = EXCLUDED.document_type_code,
        document_number = EXCLUDED.document_number,
        ordinary_hours = EXCLUDED.ordinary_hours,
        ordinary_minutes = EXCLUDED.ordinary_minutes,
        overtime_hours = EXCLUDED.overtime_hours,
        overtime_minutes = EXCLUDED.overtime_minutes,
        generated_at = NOW()
    RETURNING id INTO record_id;
    
    RETURN record_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to auto-calculate hours when attendance record is inserted/updated
CREATE OR REPLACE FUNCTION auto_calculate_attendance_hours()
RETURNS TRIGGER AS $$
DECLARE
    calc_result RECORD;
BEGIN
    -- Only calculate for present, late, or overtime records with check times
    IF NEW.status IN ('PRESENT', 'LATE') AND NEW.check_in_time IS NOT NULL AND NEW.check_out_time IS NOT NULL THEN
        -- Calculate hours using helper function
        SELECT * INTO calc_result 
        FROM calculate_worked_hours(
            NEW.check_in_time, 
            NEW.check_out_time, 
            NEW.scheduled_start_time, 
            NEW.scheduled_end_time
        );
        
        -- Update calculated fields
        NEW.worked_hours := calc_result.worked_hours;
        NEW.ordinary_hours := calc_result.ordinary_hours;
        NEW.overtime_hours := calc_result.overtime_hours;
        NEW.ordinary_minutes := calc_result.ordinary_minutes;
        NEW.overtime_minutes := calc_result.overtime_minutes;
        
        -- Calculate late minutes if applicable
        IF NEW.status = 'LATE' AND NEW.check_in_time > NEW.scheduled_start_time THEN
            NEW.late_minutes := EXTRACT(EPOCH FROM (NEW.check_in_time - NEW.scheduled_start_time)) / 60;
        END IF;
    ELSE
        -- Reset calculated fields for non-work statuses
        NEW.worked_hours := 0.00;
        NEW.ordinary_hours := 0.00;
        NEW.overtime_hours := 0.00;
        NEW.ordinary_minutes := 0;
        NEW.overtime_minutes := 0;
        NEW.late_minutes := 0;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for auto-calculating hours
CREATE TRIGGER attendance_auto_calculate_hours_trigger
    BEFORE INSERT OR UPDATE ON attendance_records
    FOR EACH ROW EXECUTE FUNCTION auto_calculate_attendance_hours();

-- Add comments for documentation
COMMENT ON TABLE suspension_types IS 'SUNAT Tabla 21: 35 tipos de suspensión laboral (perfecta e imperfecta)';
COMMENT ON TABLE attendance_records IS 'Registro diario de asistencias con cálculo automático de horas';
COMMENT ON TABLE attendance_summaries IS 'Resúmenes mensuales de asistencia para cálculos de planilla';
COMMENT ON TABLE working_day_records IS 'Registros de jornada laboral para exportación PLAME (Estructura 14)';

COMMENT ON COLUMN suspension_types.type IS 'PERFECT = Sin pago, IMPERFECT = Con subsidio';
COMMENT ON COLUMN suspension_types.category IS 'SP = Sin Pago, SI = Subsidiado';
COMMENT ON COLUMN attendance_records.ordinary_hours IS 'Horas ordinarias trabajadas (máximo 8 por día)';
COMMENT ON COLUMN attendance_records.overtime_hours IS 'Horas extras trabajadas';
COMMENT ON COLUMN attendance_summaries.effective_worked_days IS 'Días efectivamente laborados para cálculo salarial';
COMMENT ON COLUMN working_day_records.ordinary_hours IS 'Horas ordinarias para PLAME (máximo 360)';
COMMENT ON COLUMN working_day_records.overtime_hours IS 'Horas extras para PLAME (máximo 360)';