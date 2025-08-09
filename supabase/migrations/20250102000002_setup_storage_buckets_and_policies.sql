-- Setup Storage buckets and policies for Sistema de Planillas Peru
-- Migration: 20250102000002_setup_storage_buckets_and_policies.sql
-- This migration creates and configures storage buckets and their security policies

-- Note: Storage buckets creation should be done via Supabase dashboard or CLI
-- These INSERT statements are for documentation/reference only
-- Uncomment and run manually if needed:

/*
-- Create storage buckets
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES 
('documents', 'documents', false, 52428800, ARRAY['application/pdf', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/msword']::text[]),
('company-assets', 'company-assets', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml']::text[]),
('company-logos', 'company-logos', true, 2097152, ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml']::text[])
ON CONFLICT (id) DO NOTHING;
*/

-- Storage policies for documents bucket (private files)
CREATE POLICY "Users can view documents for their companies" ON storage.objects
    FOR SELECT USING (
        bucket_id = 'documents' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "HR staff can upload documents for their companies" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'documents' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
        )
    );

CREATE POLICY "HR staff can update documents for their companies" ON storage.objects
    FOR UPDATE USING (
        bucket_id = 'documents' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
        )
    );

CREATE POLICY "HR managers can delete documents for their companies" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'documents' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- Storage policies for company-assets bucket (public files like branding images)
CREATE POLICY "Anyone can view company assets" ON storage.objects
    FOR SELECT USING (bucket_id = 'company-assets');

CREATE POLICY "Company admins can upload assets for their companies" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'company-assets' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

CREATE POLICY "Company admins can update assets for their companies" ON storage.objects
    FOR UPDATE USING (
        bucket_id = 'company-assets' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

CREATE POLICY "Company admins can delete assets for their companies" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'company-assets' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

-- Storage policies for company-logos bucket (public company logos)
CREATE POLICY "Anyone can view company logos" ON storage.objects
    FOR SELECT USING (bucket_id = 'company-logos');

CREATE POLICY "Company admins can upload logos for their companies" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'company-logos' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true 
            AND role IN ('OWNER', 'ADMIN')
        )
    );

CREATE POLICY "Company admins can update logos for their companies" ON storage.objects
    FOR UPDATE USING (
        bucket_id = 'company-logos' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true 
            AND role IN ('OWNER', 'ADMIN')
        )
    );

CREATE POLICY "Company admins can delete logos for their companies" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'company-logos' AND
        (storage.foldername(name))[1] IN (
            SELECT company_id::text FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true 
            AND role IN ('OWNER', 'ADMIN')
        )
    );

-- Create helper functions for storage management

-- Function to generate storage path for company documents
CREATE OR REPLACE FUNCTION generate_document_storage_path(
    company_uuid UUID,
    document_type VARCHAR(50),
    employee_uuid UUID DEFAULT NULL,
    file_extension VARCHAR(10) DEFAULT 'pdf'
)
RETURNS TEXT AS $$
DECLARE
    timestamp_part TEXT;
    employee_part TEXT;
    random_part TEXT;
BEGIN
    -- Generate timestamp part (YYYYMMDD_HHMMSS)
    timestamp_part := TO_CHAR(NOW(), 'YYYYMMDD_HH24MISS');
    
    -- Generate employee part if provided
    IF employee_uuid IS NOT NULL THEN
        employee_part := '_emp_' || SUBSTRING(employee_uuid::TEXT FROM 1 FOR 8);
    ELSE
        employee_part := '';
    END IF;
    
    -- Generate random part for uniqueness
    random_part := '_' || SUBSTRING(gen_random_uuid()::TEXT FROM 1 FOR 8);
    
    -- Construct path: company_id/document_type/filename
    RETURN company_uuid::TEXT || '/' || 
           LOWER(document_type) || '/' ||
           timestamp_part || employee_part || random_part || '.' || file_extension;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to generate storage path for company assets
CREATE OR REPLACE FUNCTION generate_asset_storage_path(
    company_uuid UUID,
    asset_type VARCHAR(50),
    file_extension VARCHAR(10) DEFAULT 'png'
)
RETURNS TEXT AS $$
DECLARE
    timestamp_part TEXT;
    random_part TEXT;
BEGIN
    -- Generate timestamp part
    timestamp_part := TO_CHAR(NOW(), 'YYYYMMDD_HH24MISS');
    
    -- Generate random part for uniqueness
    random_part := '_' || SUBSTRING(gen_random_uuid()::TEXT FROM 1 FOR 8);
    
    -- Construct path: company_id/asset_type/filename
    RETURN company_uuid::TEXT || '/' || 
           LOWER(asset_type) || '/' ||
           timestamp_part || random_part || '.' || file_extension;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to validate file upload permissions
CREATE OR REPLACE FUNCTION validate_file_upload_permission(
    user_uuid UUID,
    company_uuid UUID,
    bucket_name TEXT,
    required_roles TEXT[] DEFAULT ARRAY['OWNER', 'ADMIN']
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Check if user has required role in the company
    RETURN EXISTS (
        SELECT 1 FROM company_users 
        WHERE user_id = user_uuid 
        AND company_id = company_uuid 
        AND is_active = true
        AND role = ANY(required_roles)
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to clean up orphaned storage files
CREATE OR REPLACE FUNCTION cleanup_orphaned_storage_files()
RETURNS INTEGER AS $$
DECLARE
    orphan_count INTEGER := 0;
    file_record RECORD;
BEGIN
    -- Find storage objects that don't have corresponding database records
    FOR file_record IN
        SELECT name, bucket_id
        FROM storage.objects
        WHERE bucket_id IN ('documents', 'company-assets', 'company-logos')
        AND name NOT IN (
            -- Check if file is referenced in generated_documents
            SELECT file_url FROM generated_documents 
            WHERE file_url LIKE '%' || name
            UNION
            -- Check if file is referenced in company_branding
            SELECT logo FROM company_branding 
            WHERE logo LIKE '%' || name
            UNION
            -- Check if file is referenced in companies
            SELECT logo FROM companies 
            WHERE logo LIKE '%' || name
        )
        AND created_at < NOW() - INTERVAL '7 days' -- Only cleanup files older than 7 days
    LOOP
        -- Delete the orphaned file
        DELETE FROM storage.objects 
        WHERE bucket_id = file_record.bucket_id AND name = file_record.name;
        
        orphan_count := orphan_count + 1;
    END LOOP;
    
    RETURN orphan_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create function to get storage usage statistics
CREATE OR REPLACE FUNCTION get_company_storage_usage(company_uuid UUID)
RETURNS TABLE (
    bucket_name TEXT,
    file_count BIGINT,
    total_size_bytes BIGINT,
    total_size_mb DECIMAL(10,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        so.bucket_id as bucket_name,
        COUNT(*)::BIGINT as file_count,
        COALESCE(SUM((so.metadata->>'size')::BIGINT), 0) as total_size_bytes,
        ROUND(COALESCE(SUM((so.metadata->>'size')::BIGINT), 0) / 1048576.0, 2) as total_size_mb
    FROM storage.objects so
    WHERE so.bucket_id IN ('documents', 'company-assets', 'company-logos')
    AND (storage.foldername(so.name))[1] = company_uuid::TEXT
    GROUP BY so.bucket_id
    ORDER BY so.bucket_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add comments for documentation
COMMENT ON FUNCTION generate_document_storage_path IS 'Generates standardized storage paths for company documents';
COMMENT ON FUNCTION generate_asset_storage_path IS 'Generates standardized storage paths for company assets';
COMMENT ON FUNCTION validate_file_upload_permission IS 'Validates if user has permission to upload files for a company';
COMMENT ON FUNCTION cleanup_orphaned_storage_files IS 'Removes storage files that are not referenced in the database';
COMMENT ON FUNCTION get_company_storage_usage IS 'Returns storage usage statistics for a company';

-- Create scheduled job to cleanup orphaned files (requires pg_cron extension)
-- This should be enabled manually if pg_cron is available:
/*
SELECT cron.schedule(
    'cleanup-orphaned-storage-files',
    '0 2 * * 0', -- Every Sunday at 2 AM
    'SELECT cleanup_orphaned_storage_files();'
);
*/
