-- Cấp quyền database và schema cho các role module do hạ tầng tạo sẵn.
-- Chạy bằng owner (tên role trùng tên database):
-- psql -v ON_ERROR_STOP=1 -f ops/sql/roles.sql
-- Tham chiếu: TS §5.3, OG §6. RLS/policy được quản lý trong migration.

DO $$
DECLARE
    database_name text := current_database();
    module_name text;
    schema_name text;
    module_role text;
BEGIN
    -- Kiểm tra đủ role trước khi thay đổi quyền.
    FOREACH module_name IN ARRAY ARRAY['platform', 'reminders', 'money', 'jobs']
    LOOP
        module_role := database_name || '_' || module_name;
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = module_role) THEN
            RAISE EXCEPTION 'Missing module role: %. Provision infrastructure roles before running roles.sql.', module_role;
        END IF;
    END LOOP;

    EXECUTE format('REVOKE ALL ON DATABASE %I FROM PUBLIC', database_name);
    REVOKE CREATE ON SCHEMA public FROM PUBLIC;

    FOR schema_name, module_name IN
        SELECT * FROM (VALUES
            ('platform', 'platform'),
            ('reminders', 'reminders'),
            ('money', 'money'),
            ('pgboss', 'jobs')
        ) AS modules(schema_name, module_name)
    LOOP
        module_role := database_name || '_' || module_name;
        EXECUTE format('GRANT CONNECT ON DATABASE %I TO %I', database_name, module_role);
        EXECUTE format('CREATE SCHEMA IF NOT EXISTS %I AUTHORIZATION %I', schema_name, current_user);
        EXECUTE format('REVOKE ALL ON SCHEMA %I FROM PUBLIC', schema_name);
        EXECUTE format('GRANT USAGE ON SCHEMA %I TO %I', schema_name, module_role);
        EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA %I TO %I', schema_name, module_role);
        EXECUTE format('GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA %I TO %I', schema_name, module_role);
        EXECUTE format('ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA %I GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO %I', current_user, schema_name, module_role);
        EXECUTE format('ALTER DEFAULT PRIVILEGES FOR ROLE %I IN SCHEMA %I GRANT USAGE, SELECT ON SEQUENCES TO %I', current_user, schema_name, module_role);

        IF module_name = 'jobs' THEN
            EXECUTE format('GRANT CREATE ON SCHEMA %I TO %I', schema_name, module_role);
        END IF;
    END LOOP;
END
$$;
