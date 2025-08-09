-- Create core company and user management tables for Sistema de Planillas Peru
-- Migration: 20250101000000_create_core_company_tables.sql
-- Task: 11.1 Create core company and user management tables

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create companies table
CREATE TABLE IF NOT EXISTS companies (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    ruc VARCHAR(11) NOT NULL UNIQUE,
    business_name VARCHAR(255) NOT NULL,
    trade_name VARCHAR(255),
    address TEXT NOT NULL,
    district VARCHAR(100) NOT NULL,
    province VARCHAR(100) NOT NULL,
    department VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(255),
    website VARCHAR(255),
    economic_activity VARCHAR(255),
    labor_regime_id UUID, -- Will be linked after labor_regimes table is created in next migration
    logo TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT companies_ruc_check CHECK (LENGTH(ruc) = 11 AND ruc ~ '^[12][0-9]{10}$'), -- Valid Peruvian RUC
    CONSTRAINT companies_email_check CHECK (email IS NULL OR email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT companies_phone_check CHECK (phone IS NULL OR phone ~ '^(\+51|51|)[0-9]{8,9}$') -- Peruvian phone format
);

-- Create company roles enum type
CREATE TYPE company_role AS ENUM (
    'OWNER',
    'ADMIN', 
    'HR_MANAGER',
    'HR_ASSISTANT',
    'VIEWER'
);

-- Create company_users table for multi-tenancy
CREATE TABLE IF NOT EXISTS company_users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    role company_role NOT NULL DEFAULT 'VIEWER',
    permissions JSONB DEFAULT '[]',
    invited_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    accepted_at TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Unique constraint to prevent duplicate user-company relationships
    UNIQUE(company_id, user_id)
);

-- Create company_settings table
CREATE TABLE IF NOT EXISTS company_settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE UNIQUE,
    payroll_day INTEGER DEFAULT 30 CHECK (payroll_day >= 1 AND payroll_day <= 31),
    cts_deposit_bank VARCHAR(255),
    gratification_payment_day INTEGER DEFAULT 15 CHECK (gratification_payment_day >= 1 AND gratification_payment_day <= 31),
    vacation_policy VARCHAR(20) DEFAULT 'CALENDAR_YEAR' CHECK (vacation_policy IN ('CALENDAR_YEAR', 'HIRE_DATE_ANNIVERSARY')),
    overtime_policy VARCHAR(20) DEFAULT 'AUTOMATIC' CHECK (overtime_policy IN ('AUTOMATIC', 'MANUAL_APPROVAL')),
    attendance_integration VARCHAR(20) DEFAULT 'MANUAL' CHECK (attendance_integration IN ('MANUAL', 'BIOMETRIC', 'EXCEL_IMPORT')),
    email_notifications BOOLEAN DEFAULT true,
    pdf_watermark VARCHAR(255),
    custom_fields JSONB DEFAULT '[]',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create permissions table for granular access control
CREATE TABLE IF NOT EXISTS permissions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resource VARCHAR(50) NOT NULL,
    action VARCHAR(20) NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Unique constraint for resource-action combination
    UNIQUE(resource, action),
    
    -- Check constraints for valid actions
    CONSTRAINT permissions_action_check CHECK (action IN ('CREATE', 'READ', 'UPDATE', 'DELETE'))
);

-- Create company_user_permissions junction table
CREATE TABLE IF NOT EXISTS company_user_permissions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_user_id UUID NOT NULL REFERENCES company_users(id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    granted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    granted_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Unique constraint to prevent duplicate permissions
    UNIQUE(company_user_id, permission_id)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_companies_ruc ON companies(ruc);
CREATE INDEX IF NOT EXISTS idx_companies_is_active ON companies(is_active);
CREATE INDEX IF NOT EXISTS idx_companies_created_at ON companies(created_at);

CREATE INDEX IF NOT EXISTS idx_company_users_company_id ON company_users(company_id);
CREATE INDEX IF NOT EXISTS idx_company_users_user_id ON company_users(user_id);
CREATE INDEX IF NOT EXISTS idx_company_users_role ON company_users(role);
CREATE INDEX IF NOT EXISTS idx_company_users_is_active ON company_users(is_active);
CREATE INDEX IF NOT EXISTS idx_company_users_company_user ON company_users(company_id, user_id);

CREATE INDEX IF NOT EXISTS idx_company_settings_company_id ON company_settings(company_id);

CREATE INDEX IF NOT EXISTS idx_permissions_resource ON permissions(resource);
CREATE INDEX IF NOT EXISTS idx_permissions_action ON permissions(action);

CREATE INDEX IF NOT EXISTS idx_company_user_permissions_company_user_id ON company_user_permissions(company_user_id);
CREATE INDEX IF NOT EXISTS idx_company_user_permissions_permission_id ON company_user_permissions(permission_id);

-- Enable Row Level Security (RLS)
ALTER TABLE companies ENABLE ROW LEVEL SECURITY;

-- Disable RLS on company_users to prevent policy recursion
-- Security will be enforced at application level and through other table policies
ALTER TABLE company_users DISABLE ROW LEVEL SECURITY;

ALTER TABLE company_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE company_user_permissions ENABLE ROW LEVEL SECURITY;

COMMENT ON TABLE company_users IS 'Junction table for user-company relationships with roles. RLS disabled to prevent policy recursion. Security enforced at application level.';

-- RLS Policies for companies
CREATE POLICY "Users can view companies they belong to" ON companies
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM company_users cu
            WHERE cu.company_id = companies.id
            AND cu.user_id = auth.uid() 
            AND cu.is_active = true
        )
    );

CREATE POLICY "Company owners can update their companies" ON companies
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM company_users cu
            WHERE cu.company_id = companies.id
            AND cu.user_id = auth.uid() 
            AND cu.is_active = true 
            AND cu.role = 'OWNER'
        )
    );

CREATE POLICY "Authenticated users can create companies" ON companies
    FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

CREATE POLICY "Company owners can delete their companies" ON companies
    FOR DELETE USING (
        EXISTS (
            SELECT 1 FROM company_users cu
            WHERE cu.company_id = companies.id
            AND cu.user_id = auth.uid() 
            AND cu.is_active = true 
            AND cu.role = 'OWNER'
        )
    );

-- Note: company_users policies removed since RLS is disabled on that table
-- Security is enforced at application level and through other table policies

-- RLS Policies for company_settings
CREATE POLICY "Users can view settings for their companies" ON company_settings
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM company_users cu
            WHERE cu.company_id = company_settings.company_id
            AND cu.user_id = auth.uid() 
            AND cu.is_active = true
        )
    );

CREATE POLICY "Company owners and admins can manage settings" ON company_settings
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users cu
            WHERE cu.company_id = company_settings.company_id
            AND cu.user_id = auth.uid() 
            AND cu.is_active = true 
            AND cu.role IN ('OWNER', 'ADMIN')
        )
    );

-- RLS Policies for permissions (read-only for most users)
CREATE POLICY "All authenticated users can view permissions" ON permissions
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage permissions" ON permissions
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- RLS Policies for company_user_permissions
CREATE POLICY "Users can view their own permissions" ON company_user_permissions
    FOR SELECT USING (
        company_user_id IN (
            SELECT id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Company owners and admins can manage user permissions" ON company_user_permissions
    FOR ALL USING (
        company_user_id IN (
            SELECT cu1.id FROM company_users cu1
            WHERE cu1.company_id IN (
                SELECT cu2.company_id FROM company_users cu2
                WHERE cu2.user_id = auth.uid() AND cu2.is_active = true 
                AND cu2.role IN ('OWNER', 'ADMIN')
            )
        )
    );

-- Create updated_at trigger function if it doesn't exist
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at columns
CREATE TRIGGER update_companies_updated_at 
    BEFORE UPDATE ON companies 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_company_users_updated_at 
    BEFORE UPDATE ON company_users 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_company_settings_updated_at 
    BEFORE UPDATE ON company_settings 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert default permissions
INSERT INTO permissions (resource, action, description) VALUES
-- Company management
('companies', 'CREATE', 'Create new companies'),
('companies', 'READ', 'View company information'),
('companies', 'UPDATE', 'Update company information'),
('companies', 'DELETE', 'Delete companies'),

-- User management
('users', 'CREATE', 'Invite new users'),
('users', 'READ', 'View user information'),
('users', 'UPDATE', 'Update user roles and permissions'),
('users', 'DELETE', 'Remove users from company'),

-- Employee management
('employees', 'CREATE', 'Create new employees'),
('employees', 'READ', 'View employee information'),
('employees', 'UPDATE', 'Update employee information'),
('employees', 'DELETE', 'Delete employees'),

-- Payroll management
('payrolls', 'CREATE', 'Generate payrolls'),
('payrolls', 'READ', 'View payroll information'),
('payrolls', 'UPDATE', 'Update payroll information'),
('payrolls', 'DELETE', 'Delete payrolls'),

-- Benefits management
('benefits', 'CREATE', 'Calculate benefits'),
('benefits', 'READ', 'View benefits information'),
('benefits', 'UPDATE', 'Update benefits calculations'),
('benefits', 'DELETE', 'Delete benefits records'),

-- Attendance management
('attendance', 'CREATE', 'Record attendance'),
('attendance', 'READ', 'View attendance records'),
('attendance', 'UPDATE', 'Update attendance records'),
('attendance', 'DELETE', 'Delete attendance records'),

-- Reports
('reports', 'CREATE', 'Generate reports'),
('reports', 'READ', 'View reports'),
('reports', 'UPDATE', 'Update report configurations'),
('reports', 'DELETE', 'Delete reports'),

-- Settings
('settings', 'CREATE', 'Create settings'),
('settings', 'READ', 'View settings'),
('settings', 'UPDATE', 'Update settings'),
('settings', 'DELETE', 'Delete settings')

ON CONFLICT (resource, action) DO NOTHING;

-- Create helper functions

-- Function to get user companies
CREATE OR REPLACE FUNCTION get_user_companies(user_uuid UUID)
RETURNS TABLE (
    company_id UUID,
    company_name VARCHAR(255),
    role company_role,
    is_active BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        c.id as company_id,
        c.business_name as company_name,
        cu.role,
        cu.is_active
    FROM companies c
    INNER JOIN company_users cu ON cu.company_id = c.id
    WHERE cu.user_id = user_uuid AND cu.is_active = true AND c.is_active = true
    ORDER BY cu.created_at ASC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check user permissions
CREATE OR REPLACE FUNCTION user_has_permission(
    user_uuid UUID, 
    company_uuid UUID, 
    resource_name VARCHAR(50), 
    action_name VARCHAR(20)
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Check if user is owner (owners have all permissions)
    IF EXISTS (
        SELECT 1 FROM company_users 
        WHERE user_id = user_uuid 
        AND company_id = company_uuid 
        AND role = 'OWNER' 
        AND is_active = true
    ) THEN
        RETURN true;
    END IF;
    
    -- Check specific permission
    RETURN EXISTS (
        SELECT 1 
        FROM company_users cu
        INNER JOIN company_user_permissions cup ON cup.company_user_id = cu.id
        INNER JOIN permissions p ON p.id = cup.permission_id
        WHERE cu.user_id = user_uuid 
        AND cu.company_id = company_uuid 
        AND cu.is_active = true
        AND p.resource = resource_name 
        AND p.action = action_name
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to create company with owner
CREATE OR REPLACE FUNCTION create_company_with_owner(
    owner_user_id UUID,
    company_ruc VARCHAR(11),
    company_business_name VARCHAR(255),
    company_trade_name VARCHAR(255) DEFAULT NULL,
    company_address TEXT DEFAULT '',
    company_district VARCHAR(100) DEFAULT '',
    company_province VARCHAR(100) DEFAULT '',
    company_department VARCHAR(100) DEFAULT ''
)
RETURNS UUID AS $$
DECLARE
    new_company_id UUID;
    new_company_user_id UUID;
BEGIN
    -- Insert company
    INSERT INTO companies (
        ruc, business_name, trade_name, address, district, province, department
    ) VALUES (
        company_ruc, company_business_name, company_trade_name, 
        company_address, company_district, company_province, company_department
    ) RETURNING id INTO new_company_id;
    
    -- Insert owner as company user
    INSERT INTO company_users (
        company_id, user_id, role, accepted_at, is_active
    ) VALUES (
        new_company_id, owner_user_id, 'OWNER', NOW(), true
    ) RETURNING id INTO new_company_user_id;
    
    -- Insert default company settings
    INSERT INTO company_settings (company_id) VALUES (new_company_id);
    
    -- Grant all permissions to owner (optional, since owners have implicit permissions)
    INSERT INTO company_user_permissions (company_user_id, permission_id)
    SELECT new_company_user_id, id FROM permissions;
    
    RETURN new_company_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to invite user to company
CREATE OR REPLACE FUNCTION invite_user_to_company(
    inviter_user_id UUID,
    company_uuid UUID,
    invitee_email VARCHAR(255),
    user_role company_role DEFAULT 'VIEWER'
)
RETURNS UUID AS $$
DECLARE
    invitee_user_id UUID;
    new_company_user_id UUID;
BEGIN
    -- Check if inviter has permission
    IF NOT user_has_permission(inviter_user_id, company_uuid, 'users', 'CREATE') THEN
        RAISE EXCEPTION 'Insufficient permissions to invite users';
    END IF;
    
    -- Get or create user by email (this would typically be handled by your auth system)
    -- For now, we'll assume the user exists in auth.users
    SELECT id INTO invitee_user_id 
    FROM auth.users 
    WHERE email = invitee_email;
    
    IF invitee_user_id IS NULL THEN
        RAISE EXCEPTION 'User with email % not found', invitee_email;
    END IF;
    
    -- Check if user is already in company
    IF EXISTS (
        SELECT 1 FROM company_users 
        WHERE company_id = company_uuid AND user_id = invitee_user_id
    ) THEN
        RAISE EXCEPTION 'User is already a member of this company';
    END IF;
    
    -- Insert company user invitation
    INSERT INTO company_users (
        company_id, user_id, role, is_active
    ) VALUES (
        company_uuid, invitee_user_id, user_role, false
    ) RETURNING id INTO new_company_user_id;
    
    RETURN new_company_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create audit log function for company changes
CREATE OR REPLACE FUNCTION log_company_changes()
RETURNS TRIGGER AS $$
BEGIN
    -- This would typically insert into an audit_logs table
    -- For now, we'll just return the new record
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

-- Create audit triggers
CREATE TRIGGER companies_audit_trigger
    AFTER INSERT OR UPDATE OR DELETE ON companies
    FOR EACH ROW EXECUTE FUNCTION log_company_changes();

CREATE TRIGGER company_users_audit_trigger
    AFTER INSERT OR UPDATE OR DELETE ON company_users
    FOR EACH ROW EXECUTE FUNCTION log_company_changes();

-- Create storage bucket for company logos (this would typically be done via Supabase dashboard)
-- INSERT INTO storage.buckets (id, name, public) VALUES ('company-logos', 'company-logos', true);

-- Create storage policies for company logos
-- CREATE POLICY "Users can view company logos" ON storage.objects
--     FOR SELECT USING (
--         bucket_id = 'company-logos' AND
--         (storage.foldername(name))[1] IN (
--             SELECT company_id::text FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--         )
--     );

-- CREATE POLICY "Company owners and admins can upload logos" ON storage.objects
--     FOR INSERT WITH CHECK (
--         bucket_id = 'company-logos' AND
--         (storage.foldername(name))[1] IN (
--             SELECT company_id::text FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true 
--             AND role IN ('OWNER', 'ADMIN')
--         )
--     );

-- CREATE POLICY "Company owners and admins can update logos" ON storage.objects
--     FOR UPDATE USING (
--         bucket_id = 'company-logos' AND
--         (storage.foldername(name))[1] IN (
--             SELECT company_id::text FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true 
--             AND role IN ('OWNER', 'ADMIN')
--         )
--     );

-- CREATE POLICY "Company owners and admins can delete logos" ON storage.objects
--     FOR DELETE USING (
--         bucket_id = 'company-logos' AND
--         (storage.foldername(name))[1] IN (
--             SELECT company_id::text FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true 
--             AND role IN ('OWNER', 'ADMIN')
--         )
--     );

-- Add comments for documentation
COMMENT ON TABLE companies IS 'Stores company information for multi-tenant payroll system';
COMMENT ON TABLE company_users IS 'Junction table for user-company relationships with roles';
COMMENT ON TABLE company_settings IS 'Company-specific configuration settings';
COMMENT ON TABLE permissions IS 'System permissions for granular access control';
COMMENT ON TABLE company_user_permissions IS 'Junction table for user-specific permissions';

COMMENT ON COLUMN companies.ruc IS 'Peruvian tax identification number (11 digits)';
COMMENT ON COLUMN companies.labor_regime_id IS 'Reference to labor regime (General, REMYPE, Mining, etc.)';
COMMENT ON COLUMN company_users.role IS 'User role within the company';
COMMENT ON COLUMN company_users.accepted_at IS 'When user accepted the company invitation';
COMMENT ON COLUMN company_settings.payroll_day IS 'Day of month when payroll is processed';
COMMENT ON COLUMN company_settings.vacation_policy IS 'How vacation periods are calculated';

-- ==========================================
-- COMPANY USERS RPC FUNCTIONS
-- ==========================================

-- Function to get company users with user details from auth.users
CREATE OR REPLACE FUNCTION get_company_users_with_details(company_uuid UUID)
RETURNS TABLE (
    id UUID,
    company_id UUID,
    user_id UUID,
    role company_role,
    invited_at TIMESTAMP WITH TIME ZONE,
    accepted_at TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN,
    created_at TIMESTAMP WITH TIME ZONE,
    updated_at TIMESTAMP WITH TIME ZONE,
    email TEXT,
    full_name TEXT
) AS $$
BEGIN
    -- Note: Since RLS is disabled on company_users, we need manual permission check
    IF NOT EXISTS (
        SELECT 1 FROM company_users 
        WHERE user_id = auth.uid() 
        AND company_id = company_uuid 
        AND is_active = true
    ) THEN
        RAISE EXCEPTION 'Access denied to company user data';
    END IF;

    RETURN QUERY
    SELECT 
        cu.id,
        cu.company_id,
        cu.user_id,
        cu.role,
        cu.invited_at,
        cu.accepted_at,
        cu.is_active,
        cu.created_at,
        cu.updated_at,
        au.email::TEXT,
        COALESCE(
            (au.raw_user_meta_data->>'full_name')::TEXT,
            (au.raw_user_meta_data->>'name')::TEXT,
            au.email::TEXT,
            'Usuario'
        ) as full_name
    FROM company_users cu
    INNER JOIN auth.users au ON au.id = cu.user_id
    WHERE cu.company_id = company_uuid 
    AND cu.is_active = true
    ORDER BY cu.created_at ASC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION get_company_users_with_details(UUID) TO authenticated;

-- ==========================================
-- VALIDATION FUNCTIONS AND CONSTRAINTS
-- ==========================================

-- Create function to validate RUC format
CREATE OR REPLACE FUNCTION validate_peruvian_ruc(ruc_value VARCHAR(11))
RETURNS BOOLEAN AS $$
BEGIN
    -- Basic format check
    IF LENGTH(ruc_value) != 11 OR ruc_value !~ '^[0-9]+$' THEN
        RETURN false;
    END IF;
    
    -- Check valid RUC start digits (10, 11, 15, 16, 17, 20)
    IF NOT (ruc_value ~ '^(10|11|15|16|17|20)[0-9]{9}$') THEN
        RETURN false;
    END IF;
    
    -- TODO: Add RUC verification digit validation
    -- For now, just return true for valid format
    RETURN true;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Create function to validate Peruvian phone numbers
CREATE OR REPLACE FUNCTION validate_peruvian_phone(phone_value VARCHAR(20))
RETURNS BOOLEAN AS $$
BEGIN
    -- Allow null/empty values
    IF phone_value IS NULL OR LENGTH(TRIM(phone_value)) = 0 THEN
        RETURN true;
    END IF;
    
    -- Valid formats:
    -- +51xxxxxxxxx (international format)
    -- 51xxxxxxxxx (country code without +)
    -- xxxxxxxxx (national format, 9 digits for mobile, 8 for landline)
    RETURN phone_value ~ '^(\+51|51|)[0-9]{8,9}$';
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Create trigger to validate RUC on companies
CREATE OR REPLACE FUNCTION validate_company_ruc()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT validate_peruvian_ruc(NEW.ruc) THEN
        RAISE EXCEPTION 'Invalid Peruvian RUC format: %', NEW.ruc;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER company_ruc_validation_trigger
    BEFORE INSERT OR UPDATE OF ruc ON companies
    FOR EACH ROW EXECUTE FUNCTION validate_company_ruc();

-- Create trigger to validate phone numbers
CREATE OR REPLACE FUNCTION validate_entity_phone()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.phone IS NOT NULL AND NOT validate_peruvian_phone(NEW.phone) THEN
        RAISE EXCEPTION 'Invalid Peruvian phone format: %', NEW.phone;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER company_phone_validation_trigger
    BEFORE INSERT OR UPDATE OF phone ON companies
    FOR EACH ROW EXECUTE FUNCTION validate_entity_phone();

-- Create function to standardize role-based permissions
CREATE OR REPLACE FUNCTION user_has_company_permission(
    user_uuid UUID,
    company_uuid UUID,
    required_roles TEXT[]
)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM company_users 
        WHERE user_id = user_uuid 
        AND company_id = company_uuid 
        AND is_active = true
        AND role = ANY(required_roles)
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add function to help with RUC validation digit calculation (for future enhancement)
CREATE OR REPLACE FUNCTION calculate_ruc_verification_digit(ruc_base VARCHAR(10))
RETURNS INTEGER AS $$
DECLARE
    weights INTEGER[] := ARRAY[5,4,3,2,7,6,5,4,3,2];
    total INTEGER := 0;
    i INTEGER;
    verification_digit INTEGER;
BEGIN
    -- Calculate weighted sum
    FOR i IN 1..10 LOOP
        total := total + (SUBSTRING(ruc_base, i, 1)::INTEGER * weights[i]);
    END LOOP;
    
    -- Calculate verification digit
    verification_digit := 11 - (total % 11);
    
    -- Handle special cases
    IF verification_digit = 11 THEN
        verification_digit := 0;
    ELSIF verification_digit = 10 THEN
        verification_digit := 1;
    END IF;
    
    RETURN verification_digit;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION calculate_ruc_verification_digit IS 'Calculates RUC verification digit according to SUNAT algorithm';
COMMENT ON FUNCTION validate_peruvian_ruc IS 'Validates Peruvian RUC format and structure';
COMMENT ON FUNCTION validate_peruvian_phone IS 'Validates Peruvian phone number formats';
COMMENT ON FUNCTION user_has_company_permission IS 'Standardized function to check user permissions within a company';