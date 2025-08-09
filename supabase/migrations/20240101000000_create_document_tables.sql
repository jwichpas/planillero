-- Create document-related tables for Sistema de Planillas Peru
-- Migration: 20240101000000_create_document_tables.sql

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create document templates table
-- Note: company_id will be linked after companies table is created
CREATE TABLE IF NOT EXISTS document_templates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    type VARCHAR(50) NOT NULL CHECK (type IN (
        'PAYSLIP',
        'CTS_CALCULATION',
        'GRATIFICATION_CALCULATION',
        'VACATION_CALCULATION',
        'LIQUIDATION',
        'ATTENDANCE_REPORT',
        'PAYROLL_SUMMARY'
    )),
    template TEXT NOT NULL,
    styles TEXT,
    is_active BOOLEAN DEFAULT true,
    company_id UUID, -- Foreign key constraint will be added later
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create generated documents table
-- Note: company_id and employee_id will be linked after companies and employees tables are created
CREATE TABLE IF NOT EXISTS generated_documents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL, -- Foreign key constraint will be added later
    employee_id UUID, -- Foreign key constraint will be added later
    document_type VARCHAR(50) NOT NULL CHECK (document_type IN (
        'PAYSLIP',
        'CTS_CALCULATION',
        'GRATIFICATION_CALCULATION',
        'VACATION_CALCULATION',
        'LIQUIDATION',
        'ATTENDANCE_REPORT',
        'PAYROLL_SUMMARY'
    )),
    template_id VARCHAR(255) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_url TEXT NOT NULL,
    file_size BIGINT NOT NULL DEFAULT 0,
    mime_type VARCHAR(100) DEFAULT 'application/pdf',
    metadata JSONB DEFAULT '{}',
    is_digitally_signed BOOLEAN DEFAULT false,
    signature_data JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE
);

-- Create document history table for audit trail
-- Note: document_id will be linked after generated_documents table is created
CREATE TABLE IF NOT EXISTS document_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    document_id UUID NOT NULL, -- Foreign key constraint will be added later
    action VARCHAR(20) NOT NULL CHECK (action IN (
        'CREATED',
        'VIEWED',
        'DOWNLOADED',
        'SIGNED',
        'DELETED'
    )),
    performed_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    performed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ip_address INET,
    user_agent TEXT,
    metadata JSONB DEFAULT '{}'
);

-- Create legal requirements table
CREATE TABLE IF NOT EXISTS legal_requirements (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    document_type VARCHAR(50) NOT NULL,
    required_fields TEXT[] NOT NULL DEFAULT '{}',
    legal_texts JSONB DEFAULT '[]',
    validation_rules JSONB DEFAULT '[]',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_document_templates_company_id ON document_templates(company_id);
CREATE INDEX IF NOT EXISTS idx_document_templates_type ON document_templates(type);
CREATE INDEX IF NOT EXISTS idx_document_templates_active ON document_templates(is_active);

CREATE INDEX IF NOT EXISTS idx_generated_documents_company_id ON generated_documents(company_id);
CREATE INDEX IF NOT EXISTS idx_generated_documents_employee_id ON generated_documents(employee_id);
CREATE INDEX IF NOT EXISTS idx_generated_documents_type ON generated_documents(document_type);
CREATE INDEX IF NOT EXISTS idx_generated_documents_created_at ON generated_documents(created_at);
CREATE INDEX IF NOT EXISTS idx_generated_documents_created_by ON generated_documents(created_by);

CREATE INDEX IF NOT EXISTS idx_document_history_document_id ON document_history(document_id);
CREATE INDEX IF NOT EXISTS idx_document_history_performed_by ON document_history(performed_by);
CREATE INDEX IF NOT EXISTS idx_document_history_performed_at ON document_history(performed_at);
CREATE INDEX IF NOT EXISTS idx_document_history_action ON document_history(action);

CREATE INDEX IF NOT EXISTS idx_legal_requirements_document_type ON legal_requirements(document_type);

-- Create Row Level Security (RLS) policies
-- Note: These policies will be created in a later migration after company_users table exists
ALTER TABLE document_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE generated_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE legal_requirements ENABLE ROW LEVEL SECURITY;

-- Note: RLS policies are commented out and will be added in migration 20250102000001_add_document_constraints_and_policies.sql
-- This is because they depend on companies, employees, and company_users tables that don't exist yet.

-- Note: RLS policies are commented out and will be added in migration 20250102000001_add_document_constraints_and_policies.sql
-- This is because they depend on companies, employees, and company_users tables that don't exist yet.

-- RLS Policies for document_templates
-- CREATE POLICY "Users can view templates for their companies" ON document_templates
--     FOR SELECT USING (
--         company_id IS NULL OR -- Global templates
--         company_id IN (
--             SELECT company_id FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--         )
--     );

-- CREATE POLICY "Users can manage templates for their companies" ON document_templates
--     FOR ALL USING (
--         company_id IN (
--             SELECT company_id FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--             AND role IN ('OWNER', 'ADMIN')
--         )
--     );

-- RLS Policies for generated_documents
-- CREATE POLICY "Users can view documents for their companies" ON generated_documents
--     FOR SELECT USING (
--         company_id IN (
--             SELECT company_id FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--         )
--     );

-- CREATE POLICY "Users can create documents for their companies" ON generated_documents
--     FOR INSERT WITH CHECK (
--         company_id IN (
--             SELECT company_id FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--         )
--         AND created_by = auth.uid()
--     );

-- CREATE POLICY "Users can update documents for their companies" ON generated_documents
--     FOR UPDATE USING (
--         company_id IN (
--             SELECT company_id FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--         )
--     );

-- CREATE POLICY "Users can delete documents for their companies" ON generated_documents
--     FOR DELETE USING (
--         company_id IN (
--             SELECT company_id FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--             AND role IN ('OWNER', 'ADMIN')
--         )
--     );

-- RLS Policies for document_history
-- CREATE POLICY "Users can view document history for their companies" ON document_history
--     FOR SELECT USING (
--         document_id IN (
--             SELECT id FROM generated_documents
--             WHERE company_id IN (
--                 SELECT company_id FROM company_users 
--                 WHERE user_id = auth.uid() AND is_active = true
--             )
--         )
--     );

-- CREATE POLICY "System can insert document history" ON document_history
--     FOR INSERT WITH CHECK (true);

-- RLS Policies for legal_requirements (read-only for most users)
-- CREATE POLICY "Users can view legal requirements" ON legal_requirements
--     FOR SELECT USING (true);

-- CREATE POLICY "Admins can manage legal requirements" ON legal_requirements
--     FOR ALL USING (
--         EXISTS (
--             SELECT 1 FROM company_users 
--             WHERE user_id = auth.uid() AND role = 'OWNER'
--         )
--     );

-- Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_document_templates_updated_at 
    BEFORE UPDATE ON document_templates 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_legal_requirements_updated_at 
    BEFORE UPDATE ON legal_requirements 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert default legal requirements
INSERT INTO legal_requirements (document_type, required_fields, legal_texts, validation_rules) VALUES
(
    'PAYSLIP',
    ARRAY[
        'employee_name',
        'document_number',
        'position',
        'basic_salary',
        'total_earnings',
        'total_deductions',
        'net_salary',
        'period',
        'company_name',
        'company_ruc'
    ],
    '[
        {
            "id": "payslip_legal_notice",
            "position": "FOOTER",
            "text": "Esta boleta de pago cumple con lo establecido en el Decreto Supremo N° 001-97-TR - Ley de Productividad y Competitividad Laboral y sus modificatorias.",
            "isRequired": true,
            "legalReference": "D.S. 001-97-TR"
        }
    ]'::jsonb,
    '[
        {
            "field": "net_salary",
            "rule": "must_be_positive",
            "message": "El salario neto debe ser mayor a cero",
            "legalReference": "D.S. 001-97-TR"
        }
    ]'::jsonb
),
(
    'CTS_CALCULATION',
    ARRAY[
        'employee_name',
        'document_number',
        'basic_salary',
        'assignacion_familiar',
        'gratification_sixth',
        'computed_salary',
        'months_worked',
        'cts_amount',
        'calculation_date'
    ],
    '[
        {
            "id": "cts_legal_notice",
            "position": "FOOTER",
            "text": "Cálculo realizado según Decreto Supremo N° 001-97-TR - TUO de la Ley de CTS",
            "isRequired": true,
            "legalReference": "D.S. 001-97-TR"
        }
    ]'::jsonb,
    '[
        {
            "field": "cts_amount",
            "rule": "must_be_positive",
            "message": "El monto de CTS debe ser mayor a cero",
            "legalReference": "D.S. 001-97-TR"
        }
    ]'::jsonb
),
(
    'GRATIFICATION_CALCULATION',
    ARRAY[
        'employee_name',
        'document_number',
        'computed_salary',
        'months_worked',
        'gratification_amount',
        'period_type',
        'calculation_date'
    ],
    '[
        {
            "id": "gratification_legal_notice",
            "position": "FOOTER",
            "text": "Cálculo realizado según Ley N° 27735 - Ley de Gratificaciones",
            "isRequired": true,
            "legalReference": "Ley N° 27735"
        }
    ]'::jsonb,
    '[
        {
            "field": "gratification_amount",
            "rule": "must_be_positive",
            "message": "El monto de gratificación debe ser mayor a cero",
            "legalReference": "Ley N° 27735"
        }
    ]'::jsonb
),
(
    'LIQUIDATION',
    ARRAY[
        'employee_name',
        'document_number',
        'termination_date',
        'termination_reason',
        'vacation_pay',
        'truncated_gratification',
        'cts_amount',
        'total_benefits',
        'net_amount'
    ],
    '[
        {
            "id": "liquidation_legal_notice",
            "position": "FOOTER",
            "text": "Liquidación realizada según Decreto Supremo N° 001-97-TR - TUO de la Ley de Productividad y Competitividad Laboral",
            "isRequired": true,
            "legalReference": "D.S. 001-97-TR"
        }
    ]'::jsonb,
    '[
        {
            "field": "net_amount",
            "rule": "must_be_calculated",
            "message": "El monto neto debe ser calculado correctamente",
            "legalReference": "D.S. 001-97-TR"
        }
    ]'::jsonb
);

-- Create storage bucket for documents (this would typically be done via Supabase dashboard)
-- INSERT INTO storage.buckets (id, name, public) VALUES ('documents', 'documents', true);

-- Create storage policies (this would typically be done via Supabase dashboard)
-- CREATE POLICY "Users can view documents for their companies" ON storage.objects
--     FOR SELECT USING (
--         bucket_id = 'documents' AND
--         (storage.foldername(name))[1] IN (
--             SELECT company_id::text FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--         )
--     );

-- CREATE POLICY "Users can upload documents for their companies" ON storage.objects
--     FOR INSERT WITH CHECK (
--         bucket_id = 'documents' AND
--         (storage.foldername(name))[1] IN (
--             SELECT company_id::text FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--         )
--     );

-- CREATE POLICY "Users can delete documents for their companies" ON storage.objects
--     FOR DELETE USING (
--         bucket_id = 'documents' AND
--         (storage.foldername(name))[1] IN (
--             SELECT company_id::text FROM company_users 
--             WHERE user_id = auth.uid() AND is_active = true
--             AND role IN ('OWNER', 'ADMIN')
--         )
--     );