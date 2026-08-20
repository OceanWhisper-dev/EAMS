--
-- PostgreSQL database dump
--

\restrict lBCxrRsn9bFsITsdbbNeghoYk3UxxYxBylEKVXR44pnmN3BQTh22gzV3a0aMOJ0

-- Dumped from database version 18.3
-- Dumped by pg_dump version 18.3

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: sys_dashboard_widgets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_dashboard_widgets (
    id bigint CONSTRAINT dashboard_widgets_id_not_null NOT NULL,
    widget_key character varying(100) CONSTRAINT dashboard_widgets_widget_key_not_null NOT NULL,
    widget_name character varying(100) CONSTRAINT dashboard_widgets_widget_name_not_null NOT NULL,
    widget_type character varying(50) CONSTRAINT dashboard_widgets_widget_type_not_null NOT NULL,
    description text,
    icon character varying(50),
    default_config text,
    sort_order integer DEFAULT 0,
    is_active boolean DEFAULT true,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    data_source_type character varying(50) DEFAULT 'sql'::character varying,
    data_source_config text,
    layout_config text DEFAULT '{"span": 24}'::jsonb,
    refresh_interval integer DEFAULT 0
);


--
-- Name: TABLE sys_dashboard_widgets; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_dashboard_widgets IS '仪表盘组件表（由 Migration 036 重命名自 dashboard_widgets）';


--
-- Name: dashboard_widgets_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dashboard_widgets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dashboard_widgets_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dashboard_widgets_id_seq OWNED BY public.sys_dashboard_widgets.id;


--
-- Name: sys_departments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_departments (
    id bigint CONSTRAINT departments_id_not_null NOT NULL,
    name character varying(100) CONSTRAINT departments_name_not_null NOT NULL,
    code character varying(50) CONSTRAINT departments_code_not_null NOT NULL,
    parent_id bigint,
    sort_order integer DEFAULT 0 CONSTRAINT departments_sort_order_not_null NOT NULL,
    status boolean DEFAULT true CONSTRAINT departments_status_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT departments_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT departments_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT departments_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT departments_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT departments_updated_by_not_null NOT NULL
);


--
-- Name: TABLE sys_departments; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_departments IS '部门表（由 Migration 036 重命名自 departments）';


--
-- Name: COLUMN sys_departments.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_departments.name IS '部门名称';


--
-- Name: COLUMN sys_departments.code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_departments.code IS '部门编码';


--
-- Name: COLUMN sys_departments.parent_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_departments.parent_id IS '上级部门ID';


--
-- Name: departments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.departments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: departments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.departments_id_seq OWNED BY public.sys_departments.id;


--
-- Name: sys_dict_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_dict_items (
    id bigint CONSTRAINT dict_items_id_not_null NOT NULL,
    dict_type_id bigint CONSTRAINT dict_items_dict_type_id_not_null NOT NULL,
    label character varying(100) CONSTRAINT dict_items_label_not_null NOT NULL,
    value character varying(100) CONSTRAINT dict_items_value_not_null NOT NULL,
    sort_order integer DEFAULT 0 CONSTRAINT dict_items_sort_order_not_null NOT NULL,
    status boolean DEFAULT true CONSTRAINT dict_items_status_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT dict_items_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT dict_items_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT dict_items_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT dict_items_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT dict_items_updated_by_not_null NOT NULL
);


--
-- Name: TABLE sys_dict_items; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_dict_items IS '字典项表（由 Migration 036 重命名自 dict_items）';


--
-- Name: COLUMN sys_dict_items.label; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_dict_items.label IS '显示值';


--
-- Name: COLUMN sys_dict_items.value; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_dict_items.value IS '存储值';


--
-- Name: dict_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dict_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dict_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dict_items_id_seq OWNED BY public.sys_dict_items.id;


--
-- Name: sys_dict_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_dict_types (
    id bigint CONSTRAINT dict_types_id_not_null NOT NULL,
    name character varying(100) CONSTRAINT dict_types_name_not_null NOT NULL,
    code character varying(50) CONSTRAINT dict_types_code_not_null NOT NULL,
    description character varying(500),
    status boolean DEFAULT true CONSTRAINT dict_types_status_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT dict_types_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT dict_types_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT dict_types_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT dict_types_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT dict_types_updated_by_not_null NOT NULL
);


--
-- Name: TABLE sys_dict_types; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_dict_types IS '字典类型表（由 Migration 036 重命名自 dict_types）';


--
-- Name: COLUMN sys_dict_types.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_dict_types.name IS '字典类型名称（如：性别）';


--
-- Name: COLUMN sys_dict_types.code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_dict_types.code IS '字典类型编码（如：gender）';


--
-- Name: dict_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dict_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dict_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dict_types_id_seq OWNED BY public.sys_dict_types.id;


--
-- Name: sys_employees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_employees (
    id bigint CONSTRAINT employees_id_not_null NOT NULL,
    employee_no character varying(50) CONSTRAINT employees_employee_no_not_null NOT NULL,
    name character varying(100) CONSTRAINT employees_name_not_null NOT NULL,
    gender character varying(10),
    phone character varying(20),
    email character varying(200),
    department_id bigint,
    "position" character varying(100),
    hire_date date,
    status boolean DEFAULT true CONSTRAINT employees_status_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT employees_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT employees_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT employees_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT employees_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT employees_updated_by_not_null NOT NULL,
    resignation_date date
);


--
-- Name: TABLE sys_employees; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_employees IS '员工表（由 Migration 036 重命名自 employees）';


--
-- Name: COLUMN sys_employees.employee_no; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_employees.employee_no IS '工号';


--
-- Name: COLUMN sys_employees.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_employees.name IS '姓名';


--
-- Name: COLUMN sys_employees.department_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_employees.department_id IS '所属部门ID';


--
-- Name: COLUMN sys_employees."position"; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_employees."position" IS '职位';


--
-- Name: COLUMN sys_employees.resignation_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_employees.resignation_date IS '离职日期，NULL表示在职';


--
-- Name: employees_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.employees_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: employees_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.employees_id_seq OWNED BY public.sys_employees.id;


--
-- Name: sys_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_messages (
    id bigint CONSTRAINT messages_id_not_null NOT NULL,
    title character varying(500) CONSTRAINT messages_title_not_null NOT NULL,
    content text DEFAULT ''::text CONSTRAINT messages_content_not_null NOT NULL,
    sender_id bigint CONSTRAINT messages_sender_id_not_null NOT NULL,
    sender_name character varying(100) CONSTRAINT messages_sender_name_not_null NOT NULL,
    receiver_id bigint CONSTRAINT messages_receiver_id_not_null NOT NULL,
    receiver_name character varying(100) CONSTRAINT messages_receiver_name_not_null NOT NULL,
    is_read boolean DEFAULT false CONSTRAINT messages_is_read_not_null NOT NULL,
    read_at timestamp with time zone,
    parent_id bigint,
    type character varying(20) DEFAULT 'personal'::character varying CONSTRAINT messages_type_not_null NOT NULL,
    priority character varying(20) DEFAULT 'normal'::character varying,
    is_deleted boolean DEFAULT false CONSTRAINT messages_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT messages_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT messages_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT messages_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT messages_updated_by_not_null NOT NULL
);


--
-- Name: TABLE sys_messages; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_messages IS '消息表（由 Migration 036 重命名自 messages）';


--
-- Name: COLUMN sys_messages.title; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.title IS '消息标题';


--
-- Name: COLUMN sys_messages.content; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.content IS '消息内容';


--
-- Name: COLUMN sys_messages.sender_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.sender_id IS '发送者用户ID';


--
-- Name: COLUMN sys_messages.sender_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.sender_name IS '发送者用户名';


--
-- Name: COLUMN sys_messages.receiver_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.receiver_id IS '接收者用户ID';


--
-- Name: COLUMN sys_messages.receiver_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.receiver_name IS '接收者用户名';


--
-- Name: COLUMN sys_messages.is_read; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.is_read IS '是否已读';


--
-- Name: COLUMN sys_messages.read_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.read_at IS '阅读时间';


--
-- Name: COLUMN sys_messages.parent_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.parent_id IS '回复的父消息ID';


--
-- Name: COLUMN sys_messages.type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.type IS '消息类型: personal(个人)/system(系统)';


--
-- Name: COLUMN sys_messages.priority; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_messages.priority IS '优先级: low/normal/high/urgent';


--
-- Name: messages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.messages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: messages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.messages_id_seq OWNED BY public.sys_messages.id;


--
-- Name: sys_operation_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_operation_logs (
    id bigint CONSTRAINT operation_logs_id_not_null NOT NULL,
    user_id bigint,
    username character varying(100),
    operation_type character varying(20) CONSTRAINT operation_logs_operation_type_not_null NOT NULL,
    module character varying(50) CONSTRAINT operation_logs_module_not_null NOT NULL,
    entity_type character varying(100),
    entity_id bigint,
    description text,
    old_value jsonb,
    new_value jsonb,
    ip_address character varying(50),
    created_at timestamp with time zone DEFAULT now() CONSTRAINT operation_logs_created_at_not_null NOT NULL
);


--
-- Name: TABLE sys_operation_logs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_operation_logs IS '操作日志表（由 Migration 036 重命名自 operation_logs）';


--
-- Name: COLUMN sys_operation_logs.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.user_id IS '操作用户ID';


--
-- Name: COLUMN sys_operation_logs.operation_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.operation_type IS '操作类型: create/update/delete';


--
-- Name: COLUMN sys_operation_logs.module; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.module IS '操作模块';


--
-- Name: COLUMN sys_operation_logs.entity_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.entity_type IS '操作实体类型';


--
-- Name: COLUMN sys_operation_logs.entity_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.entity_id IS '操作实体ID';


--
-- Name: COLUMN sys_operation_logs.description; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.description IS '操作描述';


--
-- Name: COLUMN sys_operation_logs.old_value; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.old_value IS '操作前数据(JSON)';


--
-- Name: COLUMN sys_operation_logs.new_value; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.new_value IS '操作后数据(JSON)';


--
-- Name: COLUMN sys_operation_logs.ip_address; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_operation_logs.ip_address IS '操作IP地址';


--
-- Name: operation_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.operation_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: operation_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.operation_logs_id_seq OWNED BY public.sys_operation_logs.id;


--
-- Name: sys_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_permissions (
    id bigint CONSTRAINT permissions_id_not_null NOT NULL,
    name character varying(100) CONSTRAINT permissions_name_not_null NOT NULL,
    code character varying(100) CONSTRAINT permissions_code_not_null NOT NULL,
    type character varying(20) DEFAULT 'menu'::character varying CONSTRAINT permissions_type_not_null NOT NULL,
    parent_id bigint,
    path character varying(500),
    icon character varying(100),
    sort_order integer DEFAULT 0 CONSTRAINT permissions_sort_order_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT permissions_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT permissions_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT permissions_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT permissions_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT permissions_updated_by_not_null NOT NULL
);


--
-- Name: TABLE sys_permissions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_permissions IS '权限表（由 Migration 036 重命名自 permissions）';


--
-- Name: COLUMN sys_permissions.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_permissions.name IS '权限名称';


--
-- Name: COLUMN sys_permissions.code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_permissions.code IS '权限编码（如 system:user:create）';


--
-- Name: COLUMN sys_permissions.type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_permissions.type IS '权限类型: menu(菜单)/button(按钮)/api(接口)';


--
-- Name: COLUMN sys_permissions.path; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_permissions.path IS '前端路由路径';


--
-- Name: COLUMN sys_permissions.icon; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_permissions.icon IS '菜单图标';


--
-- Name: permissions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: permissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.permissions_id_seq OWNED BY public.sys_permissions.id;


--
-- Name: sys_role_dashboard_config; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_role_dashboard_config (
    id bigint CONSTRAINT role_dashboard_config_id_not_null NOT NULL,
    role_id bigint CONSTRAINT role_dashboard_config_role_id_not_null NOT NULL,
    widget_key character varying(100) CONSTRAINT role_dashboard_config_widget_key_not_null NOT NULL,
    is_enabled boolean DEFAULT true,
    config text,
    sort_order integer DEFAULT 0,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now()
);


--
-- Name: TABLE sys_role_dashboard_config; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_role_dashboard_config IS '角色仪表盘配置表（由 Migration 036 重命名自 role_dashboard_config）';


--
-- Name: role_dashboard_config_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.role_dashboard_config_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: role_dashboard_config_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.role_dashboard_config_id_seq OWNED BY public.sys_role_dashboard_config.id;


--
-- Name: sys_role_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_role_permissions (
    id bigint CONSTRAINT role_permissions_id_not_null NOT NULL,
    role_id bigint CONSTRAINT role_permissions_role_id_not_null NOT NULL,
    permission_id bigint CONSTRAINT role_permissions_permission_id_not_null NOT NULL
);


--
-- Name: TABLE sys_role_permissions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_role_permissions IS '角色权限关联表（由 Migration 036 重命名自 role_permissions）';


--
-- Name: role_permissions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.role_permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: role_permissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.role_permissions_id_seq OWNED BY public.sys_role_permissions.id;


--
-- Name: sys_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_roles (
    id bigint CONSTRAINT roles_id_not_null NOT NULL,
    name character varying(100) CONSTRAINT roles_name_not_null NOT NULL,
    code character varying(50) CONSTRAINT roles_code_not_null NOT NULL,
    description character varying(500),
    status boolean DEFAULT true CONSTRAINT roles_status_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT roles_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT roles_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT roles_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT roles_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT roles_updated_by_not_null NOT NULL
);


--
-- Name: TABLE sys_roles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_roles IS '角色表（由 Migration 036 重命名自 roles）';


--
-- Name: COLUMN sys_roles.name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_roles.name IS '角色名称';


--
-- Name: COLUMN sys_roles.code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_roles.code IS '角色编码';


--
-- Name: COLUMN sys_roles.description; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_roles.description IS '角色描述';


--
-- Name: roles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.roles_id_seq OWNED BY public.sys_roles.id;


--
-- Name: sys_config; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_config (
    id bigint NOT NULL,
    config_key character varying(100) NOT NULL,
    config_value text DEFAULT ''::text NOT NULL,
    description character varying(500) DEFAULT ''::character varying NOT NULL,
    updated_by bigint,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE sys_config; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_config IS '系统配置表';


--
-- Name: COLUMN sys_config.config_key; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_config.config_key IS '配置键';


--
-- Name: COLUMN sys_config.config_value; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_config.config_value IS '配置值';


--
-- Name: COLUMN sys_config.description; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_config.description IS '配置说明';


--
-- Name: sys_config_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sys_config_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sys_config_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sys_config_id_seq OWNED BY public.sys_config.id;


--
-- Name: sys_data_permission_rules; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_data_permission_rules (
    id bigint CONSTRAINT data_permission_rules_id_not_null NOT NULL,
    role_id bigint CONSTRAINT data_permission_rules_role_id_not_null NOT NULL,
    module character varying(50) CONSTRAINT data_permission_rules_module_not_null NOT NULL,
    data_scope character varying(20) DEFAULT 'DEPARTMENT'::character varying CONSTRAINT data_permission_rules_data_scope_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT data_permission_rules_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT data_permission_rules_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT data_permission_rules_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT data_permission_rules_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT data_permission_rules_updated_by_not_null NOT NULL
);


--
-- Name: TABLE sys_data_permission_rules; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_data_permission_rules IS '数据权限规则表（由 Migration 038 重命名自 data_permission_rules）';


--
-- Name: COLUMN sys_data_permission_rules.role_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_data_permission_rules.role_id IS '角色ID';


--
-- Name: COLUMN sys_data_permission_rules.module; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_data_permission_rules.module IS '模块标识(如 attendance)';


--
-- Name: COLUMN sys_data_permission_rules.data_scope; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_data_permission_rules.data_scope IS '数据范围: ALL=全部数据, DEPARTMENT=本部门数据';


--
-- Name: sys_data_permission_rules_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sys_data_permission_rules_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sys_data_permission_rules_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sys_data_permission_rules_id_seq OWNED BY public.sys_data_permission_rules.id;


--
-- Name: sys_user_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_user_roles (
    id bigint CONSTRAINT user_roles_id_not_null NOT NULL,
    user_id bigint CONSTRAINT user_roles_user_id_not_null NOT NULL,
    role_id bigint CONSTRAINT user_roles_role_id_not_null NOT NULL
);


--
-- Name: TABLE sys_user_roles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_user_roles IS '用户角色关联表（由 Migration 036 重命名自 user_roles）';


--
-- Name: sys_users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sys_users (
    id bigint CONSTRAINT users_id_not_null NOT NULL,
    username character varying(100) CONSTRAINT users_username_not_null NOT NULL,
    password_hash character varying(500) CONSTRAINT users_password_hash_not_null NOT NULL,
    employee_id bigint,
    status boolean DEFAULT true CONSTRAINT users_status_not_null NOT NULL,
    last_login_at timestamp with time zone,
    is_deleted boolean DEFAULT false CONSTRAINT users_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT users_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT users_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT users_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT users_updated_by_not_null NOT NULL,
    force_change_password boolean DEFAULT false CONSTRAINT users_force_change_password_not_null NOT NULL
);


--
-- Name: TABLE sys_users; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sys_users IS '用户表（由 Migration 036 重命名自 users）';


--
-- Name: COLUMN sys_users.username; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_users.username IS '用户名';


--
-- Name: COLUMN sys_users.password_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_users.password_hash IS 'BCrypt密码哈希';


--
-- Name: COLUMN sys_users.employee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_users.employee_id IS '关联员工ID';


--
-- Name: COLUMN sys_users.last_login_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_users.last_login_at IS '最后登录时间';


--
-- Name: COLUMN sys_users.force_change_password; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sys_users.force_change_password IS '是否强制修改密码（密码重置后开启，修改密码后关闭）';


--
-- Name: user_roles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_roles_id_seq OWNED BY public.sys_user_roles.id;


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.sys_users.id;


--
-- Name: sys_config id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_config ALTER COLUMN id SET DEFAULT nextval('public.sys_config_id_seq'::regclass);


--
-- Name: sys_dashboard_widgets id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dashboard_widgets ALTER COLUMN id SET DEFAULT nextval('public.dashboard_widgets_id_seq'::regclass);


--
-- Name: sys_data_permission_rules id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_data_permission_rules ALTER COLUMN id SET DEFAULT nextval('public.sys_data_permission_rules_id_seq'::regclass);


--
-- Name: sys_departments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_departments ALTER COLUMN id SET DEFAULT nextval('public.departments_id_seq'::regclass);


--
-- Name: sys_dict_items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dict_items ALTER COLUMN id SET DEFAULT nextval('public.dict_items_id_seq'::regclass);


--
-- Name: sys_dict_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dict_types ALTER COLUMN id SET DEFAULT nextval('public.dict_types_id_seq'::regclass);


--
-- Name: sys_employees id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_employees ALTER COLUMN id SET DEFAULT nextval('public.employees_id_seq'::regclass);


--
-- Name: sys_messages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_messages ALTER COLUMN id SET DEFAULT nextval('public.messages_id_seq'::regclass);


--
-- Name: sys_operation_logs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_operation_logs ALTER COLUMN id SET DEFAULT nextval('public.operation_logs_id_seq'::regclass);


--
-- Name: sys_permissions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_permissions ALTER COLUMN id SET DEFAULT nextval('public.permissions_id_seq'::regclass);


--
-- Name: sys_role_dashboard_config id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_dashboard_config ALTER COLUMN id SET DEFAULT nextval('public.role_dashboard_config_id_seq'::regclass);


--
-- Name: sys_role_permissions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_permissions ALTER COLUMN id SET DEFAULT nextval('public.role_permissions_id_seq'::regclass);


--
-- Name: sys_roles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_roles ALTER COLUMN id SET DEFAULT nextval('public.roles_id_seq'::regclass);


--
-- Name: sys_user_roles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_user_roles ALTER COLUMN id SET DEFAULT nextval('public.user_roles_id_seq'::regclass);


--
-- Name: sys_users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Data for Name: sys_config; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_config (id, config_key, config_value, description, updated_by, updated_at) FROM stdin;
1	sign_default_address	济南市历城区大桥路117号零点物流港A区八排东5库	签呈默认地址（Add字段）	1	2026-07-29 10:50:17.276761+08
2	sign_default_fax	0531-88639863	签呈默认传真（Fax字段）	1	2026-07-29 10:50:17.305402+08
7	sign_default_tel	0531-88639870	签呈默认电话（Tel字段）	\N	2026-07-29 13:35:22.156246+08
\.


--
-- Data for Name: sys_dashboard_widgets; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_dashboard_widgets (id, widget_key, widget_name, widget_type, description, icon, default_config, sort_order, is_active, created_at, updated_at, data_source_type, data_source_config, layout_config, refresh_interval) FROM stdin;
5	stat_messages	消息统计	stat_card	显示未读消息数	Message	{"api": "/dashboard/stats/unread_messages", "color": "#909399"}	5	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{"type": "unread_messages"}	{"span": 6}	0
6	recent_logs	最近操作日志	list	显示最近10条操作日志	Document	{"api": "/operation-log?pageSize=10", "limit": 10}	10	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{"type": "recent_logs", "limit": 10}	{"span": 6}	0
7	quick_actions	快捷操作	quick_links	常用功能快捷入口	Setting	{"links": [{"path": "/system/user", "label": "用户管理"}, {"path": "/system/employee", "label": "员工管理"}, {"path": "/system/department", "label": "部门管理"}]}	20	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{}	{"span": 24}	0
8	welcome_card	欢迎卡片	info_card	显示欢迎信息和用户信息	Sunrise	{}	0	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{}	{"span": 24}	0
1	stat_departments	部门统计	stat_card	显示部门总数	OfficeBuilding	{"api": "/dashboard/stats/departments", "color": "#409eff"}	1	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{"type": "count", "table": "sys_departments", "condition": "is_deleted = FALSE"}	{"span": 6}	0
2	stat_employees	员工统计	stat_card	显示员工总数	User	{"api": "/dashboard/stats/employees", "color": "#67c23a"}	2	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{"type": "count", "table": "sys_employees", "condition": "is_deleted = FALSE"}	{"span": 6}	0
3	stat_users	用户统计	stat_card	显示用户总数	Avatar	{"api": "/dashboard/stats/users", "color": "#e6a23c"}	3	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{"type": "count", "table": "sys_users", "condition": "is_deleted = FALSE"}	{"span": 6}	0
4	stat_roles	角色统计	stat_card	显示角色总数	Key	{"api": "/dashboard/stats/roles", "color": "#f56c6c"}	4	t	2026-05-25 13:01:32.89964	2026-05-25 13:01:32.89964	builtin	{"type": "count", "table": "sys_roles", "condition": "is_deleted = FALSE"}	{"span": 6}	0
\.


--
-- Data for Name: sys_data_permission_rules; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_data_permission_rules (id, role_id, module, data_scope, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: sys_departments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_departments (id, name, code, parent_id, sort_order, status, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
1	总公司	head_office	\N	0	t	f	2026-05-25 13:01:16.191141+08	1	2026-05-25 13:56:09.776218+08	1
\.


--
-- Data for Name: sys_dict_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_dict_items (id, dict_type_id, label, value, sort_order, status, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: sys_dict_types; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_dict_types (id, name, code, description, status, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: sys_employees; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_employees (id, employee_no, name, gender, phone, email, department_id, "position", hire_date, status, is_deleted, created_at, created_by, updated_at, updated_by, resignation_date) FROM stdin;
1	ADMIN	系统管理员				1	系统管理员	\N	t	f	2026-05-25 13:01:16.207912+08	1	2026-06-02 12:01:27.674845+08	1	\N
\.


--
-- Data for Name: sys_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_messages (id, title, content, sender_id, sender_name, receiver_id, receiver_name, is_read, read_at, parent_id, type, priority, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: sys_operation_logs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_operation_logs (id, user_id, username, operation_type, module, entity_type, entity_id, description, old_value, new_value, ip_address, created_at) FROM stdin;
\.


--
-- Data for Name: sys_permissions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_permissions (id, name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
13	导入所有员工考勤	attendance:import-all	button	12	\N	\N	1	f	2026-05-27 13:29:21.27477+08	1	2026-05-27 13:29:21.27477+08	1
14	导入考勤	attendance:import	button	12	\N	\N	2	f	2026-05-27 13:29:21.27477+08	1	2026-05-27 13:29:21.27477+08	1
15	打印报表	attendance:print	button	12	\N	\N	3	f	2026-05-27 13:29:21.27477+08	1	2026-05-27 13:29:21.27477+08	1
16	导出报表	attendance:export	button	12	\N	\N	4	f	2026-05-27 13:29:21.27477+08	1	2026-05-27 13:29:21.27477+08	1
17	同步HWATT员工	attendance:sync-employees	button	12	\N	\N	5	f	2026-05-27 13:29:21.27477+08	1	2026-05-27 13:29:21.27477+08	1
18	考勤报表	attendance:report	menu	12	/attendance/report	Calendar	1	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
19	考勤类型	attendance:day-type	menu	12	/attendance/day-type	CollectionTag	2	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
20	排班类别	attendance:scheme-class	menu	12	/attendance/scheme-class	Tickets	3	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
21	计划标准时间	attendance:plan-time	menu	12	/attendance/plan-time	Clock	4	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
22	节假日管理	attendance:holiday	menu	12	/attendance/holiday	Sunny	5	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
23	费用计算规则	attendance:fee-calculator	menu	12	/attendance/fee-calculator	Coin	6	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
25	员工关联班次	attendance:employee-ref-class	menu	12	/attendance/employee-ref-class	Link	8	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
26	同步打卡记录	attendance:sync-card-records	button	12	\N	\N	6	f	2026-05-28 10:52:26.265066+08	1	2026-05-28 10:52:26.265066+08	1
12	考勤管理	attendance	menu	\N	/attendance	\N	1	f	2026-05-27 11:41:50.538503+08	1	2026-06-11 12:46:57.116302+08	1
24	数据导入_员工/考勤	attendance:employee-list	menu	12	/attendance/attendance-employees	User	7	f	2026-05-28 10:52:26.265066+08	1	2026-06-02 12:28:20.87943+08	1
27	数据权限配置	data-permission:config	menu	12	/attendance/data-permission	Setting	9	f	2026-06-02 14:31:54.723276+08	1	2026-06-02 14:31:54.723276+08	1
46	单据修改	erp-vouchmodify	menu	38	\N	\N	20	f	2026-06-17 14:00:39.274445+08	0	2026-06-17 14:00:39.274445+08	0
38	ERP辅助	erp	menu	\N	\N	Document	8	f	2026-06-14 13:51:56.158565+08	1	2026-06-14 13:51:56.158565+08	1
11	考勤查询	attendance:report:search	button	12	\N	\N	1	f	2026-05-27 11:38:04.479782+08	1	2026-06-11 12:47:41.954884+08	1
39	发货日期修改	erp-vouchmodify:date	button	46	\N	\N	1	f	2026-06-14 13:51:56.16252+08	1	2026-06-14 13:51:56.16252+08	1
40	订单客户修改	erp-vouchmodify:order	button	46	\N	\N	2	f	2026-06-14 13:51:56.164673+08	1	2026-06-14 13:51:56.164673+08	1
47	设置	erp-settings	menu	38	\N	\N	30	f	2026-06-17 14:00:39.274445+08	0	2026-06-17 14:00:39.274445+08	0
28	报表管理	erp-report	menu	38	/main/reports	TrendCharts	10	f	2026-06-08 12:27:24.834636+08	1	2026-06-08 12:27:24.834636+08	1
29	报表查看	erp-report:view	button	28	\N	\N	1	f	2026-06-08 12:27:24.834636+08	1	2026-06-08 12:27:24.834636+08	1
30	报表创建	erp-report:create	button	28	\N	\N	2	f	2026-06-08 12:27:24.834636+08	1	2026-06-08 12:27:24.834636+08	1
31	报表编辑	erp-report:edit	button	28	\N	\N	3	f	2026-06-08 12:27:24.834636+08	1	2026-06-08 12:27:24.834636+08	1
32	报表删除	erp-report:delete	button	28	\N	\N	4	f	2026-06-08 12:27:24.834636+08	1	2026-06-08 12:27:24.834636+08	1
33	报表导出	erp-report:export	button	28	\N	\N	5	f	2026-06-08 12:27:24.834636+08	1	2026-06-08 12:27:24.834636+08	1
44	报表设计	erp-report:designer	button	28	\N	\N	9	f	2026-06-14 15:50:32.075161+08	1	2026-06-14 15:50:32.075161+08	1
37	报表权限	erp-report:permission	button	28	\N	\N	8	f	2026-06-11 12:17:33.458503+08	1	2026-06-11 12:39:05.580751+08	1
41	发货单客户修改	erp-vouchmodify:dispatch	button	46	\N	\N	3	f	2026-06-14 13:51:56.166114+08	1	2026-06-14 13:51:56.166114+08	1
42	修改模板	erp-vouchmodify:template	button	46	\N	\N	4	f	2026-06-14 13:51:56.16732+08	1	2026-06-14 13:51:56.16732+08	1
43	修改日志	erp-vouchmodify:log	button	46	\N	\N	5	f	2026-06-14 13:51:56.168641+08	1	2026-06-14 13:51:56.168641+08	1
35	数据源配置	erp-settings:datasource	menu	47	\N	\N	6	f	2026-06-11 12:17:33.452693+08	1	2026-06-11 12:38:43.067457+08	1
36	业务员对照	erp-settings:salesperson	menu	47	\N	\N	7	f	2026-06-11 12:17:33.457095+08	1	2026-06-11 12:39:29.769529+08	1
48	OA审批	oa-signform	menu	\N	\N	\N	6	f	2026-07-02 15:00:47.745226+08	1	2026-07-02 15:00:47.745226+08	1
52	查看签呈	oa-signform:view	button	48	\N	\N	1	f	2026-07-29 16:06:42.384646+08	1	2026-07-29 16:06:42.384646+08	1
53	删除签呈	oa-signform:delete	button	48	\N	\N	4	f	2026-07-29 16:06:42.384646+08	1	2026-07-29 16:06:42.384646+08	1
49	新建签呈（含编辑）	oa-signform:create	button	48	\N	\N	2	f	2026-07-02 15:00:47.745226+08	1	2026-07-29 16:06:42.384646+08	1
50	审批签呈	oa-signform:approve	button	48	\N	\N	3	f	2026-07-02 15:00:47.745226+08	1	2026-07-29 16:06:42.384646+08	1
51	模板管理	oa-signform:template	button	48	\N	\N	5	f	2026-07-02 15:00:47.745226+08	1	2026-07-29 16:06:42.384646+08	1
\.


--
-- Data for Name: sys_role_dashboard_config; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_role_dashboard_config (id, role_id, widget_key, is_enabled, config, sort_order, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: sys_role_permissions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_role_permissions (id, role_id, permission_id) FROM stdin;
292	1	12
293	1	13
294	1	18
295	1	11
296	1	14
297	1	19
298	1	15
299	1	20
300	1	16
301	1	21
302	1	17
303	1	22
304	1	26
305	1	23
306	1	24
307	1	25
308	1	48
309	1	52
310	1	49
311	1	50
312	1	53
313	1	51
314	1	38
315	1	28
316	1	29
317	1	30
318	1	31
319	1	32
320	1	33
321	1	37
322	1	44
323	1	46
324	1	39
325	1	40
326	1	41
327	1	42
328	1	43
329	1	47
330	1	35
331	1	36
\.


--
-- Data for Name: sys_roles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_roles (id, name, code, description, status, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
1	超级管理员	super_admin	系统超级管理员，拥有所有权限	t	f	2026-05-25 13:01:16.188712+08	1	2026-05-25 13:01:16.188712+08	1
\.


--
-- Data for Name: sys_user_roles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_user_roles (id, user_id, role_id) FROM stdin;
40	1	1
\.


--
-- Data for Name: sys_users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sys_users (id, username, password_hash, employee_id, status, last_login_at, is_deleted, created_at, created_by, updated_at, updated_by, force_change_password) FROM stdin;
1	admin	$2a$11$RvHGzGOXKmEJ968isQWKSuleBGV16e.tr2iwi2.P4Md4oTaoRBtvW	1	t	2026-07-30 21:08:14.846245+08	f	2026-05-25 13:01:16.21971+08	1	2026-05-25 13:01:16.21971+08	1	f
\.


--
-- Name: dashboard_widgets_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.dashboard_widgets_id_seq', 13, true);


--
-- Name: departments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.departments_id_seq', 9, true);


--
-- Name: dict_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.dict_items_id_seq', 1, false);


--
-- Name: dict_types_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.dict_types_id_seq', 1, false);


--
-- Name: employees_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.employees_id_seq', 46, true);


--
-- Name: messages_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.messages_id_seq', 1, false);


--
-- Name: operation_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.operation_logs_id_seq', 40310, true);


--
-- Name: permissions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.permissions_id_seq', 53, true);


--
-- Name: role_dashboard_config_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.role_dashboard_config_id_seq', 62, true);


--
-- Name: role_permissions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.role_permissions_id_seq', 331, true);


--
-- Name: roles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.roles_id_seq', 10, true);


--
-- Name: sys_config_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.sys_config_id_seq', 7, true);


--
-- Name: sys_data_permission_rules_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.sys_data_permission_rules_id_seq', 4, true);


--
-- Name: user_roles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.user_roles_id_seq', 75, true);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.users_id_seq', 33, true);


--
-- Name: sys_dashboard_widgets dashboard_widgets_widget_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dashboard_widgets
    ADD CONSTRAINT dashboard_widgets_widget_key_key UNIQUE (widget_key);


--
-- Name: sys_role_dashboard_config role_dashboard_config_role_id_widget_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_dashboard_config
    ADD CONSTRAINT role_dashboard_config_role_id_widget_key_key UNIQUE (role_id, widget_key);


--
-- Name: sys_config sys_config_config_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_config
    ADD CONSTRAINT sys_config_config_key_key UNIQUE (config_key);


--
-- Name: sys_config sys_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_config
    ADD CONSTRAINT sys_config_pkey PRIMARY KEY (id);


--
-- Name: sys_dashboard_widgets sys_dashboard_widgets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dashboard_widgets
    ADD CONSTRAINT sys_dashboard_widgets_pkey PRIMARY KEY (id);


--
-- Name: sys_data_permission_rules sys_data_permission_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_data_permission_rules
    ADD CONSTRAINT sys_data_permission_rules_pkey PRIMARY KEY (id);


--
-- Name: sys_departments sys_departments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_departments
    ADD CONSTRAINT sys_departments_pkey PRIMARY KEY (id);


--
-- Name: sys_dict_items sys_dict_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dict_items
    ADD CONSTRAINT sys_dict_items_pkey PRIMARY KEY (id);


--
-- Name: sys_dict_types sys_dict_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dict_types
    ADD CONSTRAINT sys_dict_types_pkey PRIMARY KEY (id);


--
-- Name: sys_employees sys_employees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_employees
    ADD CONSTRAINT sys_employees_pkey PRIMARY KEY (id);


--
-- Name: sys_messages sys_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_messages
    ADD CONSTRAINT sys_messages_pkey PRIMARY KEY (id);


--
-- Name: sys_operation_logs sys_operation_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_operation_logs
    ADD CONSTRAINT sys_operation_logs_pkey PRIMARY KEY (id);


--
-- Name: sys_permissions sys_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_permissions
    ADD CONSTRAINT sys_permissions_pkey PRIMARY KEY (id);


--
-- Name: sys_role_dashboard_config sys_role_dashboard_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_dashboard_config
    ADD CONSTRAINT sys_role_dashboard_config_pkey PRIMARY KEY (id);


--
-- Name: sys_role_permissions sys_role_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_permissions
    ADD CONSTRAINT sys_role_permissions_pkey PRIMARY KEY (id);


--
-- Name: sys_roles sys_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_roles
    ADD CONSTRAINT sys_roles_pkey PRIMARY KEY (id);


--
-- Name: sys_user_roles sys_user_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_user_roles
    ADD CONSTRAINT sys_user_roles_pkey PRIMARY KEY (id);


--
-- Name: sys_users sys_users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_users
    ADD CONSTRAINT sys_users_pkey PRIMARY KEY (id);


--
-- Name: idx_departments_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_departments_parent_id ON public.sys_departments USING btree (parent_id);


--
-- Name: idx_dict_items_dict_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dict_items_dict_type_id ON public.sys_dict_items USING btree (dict_type_id);


--
-- Name: idx_dict_items_sort; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dict_items_sort ON public.sys_dict_items USING btree (dict_type_id, sort_order);


--
-- Name: idx_employees_department_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_employees_department_id ON public.sys_employees USING btree (department_id);


--
-- Name: idx_employees_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_employees_name ON public.sys_employees USING btree (name);


--
-- Name: idx_employees_no; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_employees_no ON public.sys_employees USING btree (employee_no) WHERE (is_deleted = false);


--
-- Name: idx_messages_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_created_at ON public.sys_messages USING btree (created_at DESC);


--
-- Name: idx_messages_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_parent_id ON public.sys_messages USING btree (parent_id);


--
-- Name: idx_messages_receiver_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_receiver_id ON public.sys_messages USING btree (receiver_id);


--
-- Name: idx_messages_receiver_unread; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_receiver_unread ON public.sys_messages USING btree (receiver_id, is_read) WHERE (is_deleted = false);


--
-- Name: idx_messages_sender_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_sender_id ON public.sys_messages USING btree (sender_id);


--
-- Name: idx_operation_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_operation_logs_created_at ON public.sys_operation_logs USING btree (created_at);


--
-- Name: idx_operation_logs_entity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_operation_logs_entity ON public.sys_operation_logs USING btree (entity_type, entity_id);


--
-- Name: idx_operation_logs_module; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_operation_logs_module ON public.sys_operation_logs USING btree (module);


--
-- Name: idx_operation_logs_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_operation_logs_user_id ON public.sys_operation_logs USING btree (user_id);


--
-- Name: idx_permissions_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_permissions_parent_id ON public.sys_permissions USING btree (parent_id);


--
-- Name: idx_role_permissions_permission_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_role_permissions_permission_id ON public.sys_role_permissions USING btree (permission_id);


--
-- Name: idx_role_permissions_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_role_permissions_unique ON public.sys_role_permissions USING btree (role_id, permission_id);


--
-- Name: idx_roles_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_roles_code ON public.sys_roles USING btree (code) WHERE (is_deleted = false);


--
-- Name: idx_sys_data_permission_rules_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_sys_data_permission_rules_unique ON public.sys_data_permission_rules USING btree (role_id, module) WHERE (is_deleted = false);


--
-- Name: idx_sys_departments_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_sys_departments_code ON public.sys_departments USING btree (code) WHERE (is_deleted = false);


--
-- Name: idx_sys_dict_types_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_sys_dict_types_code ON public.sys_dict_types USING btree (code) WHERE (is_deleted = false);


--
-- Name: idx_sys_permissions_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_sys_permissions_code ON public.sys_permissions USING btree (code) WHERE (is_deleted = false);


--
-- Name: idx_sys_users_username; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_sys_users_username ON public.sys_users USING btree (username) WHERE (is_deleted = false);


--
-- Name: idx_user_roles_role_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_roles_role_id ON public.sys_user_roles USING btree (role_id);


--
-- Name: idx_user_roles_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_user_roles_unique ON public.sys_user_roles USING btree (user_id, role_id);


--
-- Name: idx_users_employee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_users_employee_id ON public.sys_users USING btree (employee_id) WHERE (is_deleted = false);


--
-- Name: sys_departments departments_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_departments
    ADD CONSTRAINT departments_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.sys_departments(id);


--
-- Name: sys_dict_items dict_items_dict_type_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dict_items
    ADD CONSTRAINT dict_items_dict_type_id_fkey FOREIGN KEY (dict_type_id) REFERENCES public.sys_dict_types(id) ON DELETE CASCADE;


--
-- Name: sys_employees employees_department_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_employees
    ADD CONSTRAINT employees_department_id_fkey FOREIGN KEY (department_id) REFERENCES public.sys_departments(id);


--
-- Name: sys_data_permission_rules fk_sys_data_permission_rules_role; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_data_permission_rules
    ADD CONSTRAINT fk_sys_data_permission_rules_role FOREIGN KEY (role_id) REFERENCES public.sys_roles(id);


--
-- Name: sys_messages messages_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_messages
    ADD CONSTRAINT messages_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.sys_messages(id);


--
-- Name: sys_messages messages_receiver_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_messages
    ADD CONSTRAINT messages_receiver_id_fkey FOREIGN KEY (receiver_id) REFERENCES public.sys_users(id) ON DELETE CASCADE;


--
-- Name: sys_messages messages_sender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_messages
    ADD CONSTRAINT messages_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES public.sys_users(id) ON DELETE CASCADE;


--
-- Name: sys_permissions permissions_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_permissions
    ADD CONSTRAINT permissions_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.sys_permissions(id);


--
-- Name: sys_role_dashboard_config role_dashboard_config_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_dashboard_config
    ADD CONSTRAINT role_dashboard_config_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.sys_roles(id) ON DELETE CASCADE;


--
-- Name: sys_role_permissions role_permissions_permission_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_permissions
    ADD CONSTRAINT role_permissions_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES public.sys_permissions(id) ON DELETE CASCADE;


--
-- Name: sys_role_permissions role_permissions_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_permissions
    ADD CONSTRAINT role_permissions_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.sys_roles(id) ON DELETE CASCADE;


--
-- Name: sys_user_roles user_roles_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_user_roles
    ADD CONSTRAINT user_roles_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.sys_roles(id) ON DELETE CASCADE;


--
-- Name: sys_user_roles user_roles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_user_roles
    ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.sys_users(id) ON DELETE CASCADE;


--
-- Name: sys_users users_employee_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_users
    ADD CONSTRAINT users_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES public.sys_employees(id);


--
-- PostgreSQL database dump complete
--

\unrestrict lBCxrRsn9bFsITsdbbNeghoYk3UxxYxBylEKVXR44pnmN3BQTh22gzV3a0aMOJ0

