--
-- PostgreSQL database dump
--

\restrict xO0B5IvKzBCbB4gfRv0NLWYw49gKY7azkiWh8JC2QXcw5Tjh3XB8yuzmImVKd7D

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
-- Name: erp_rpt_bookmark; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_bookmark (
    id bigint CONSTRAINT rpt_bookmark_id_not_null NOT NULL,
    user_id bigint CONSTRAINT rpt_bookmark_user_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_bookmark_report_id_not_null NOT NULL,
    sort_order integer DEFAULT 0 CONSTRAINT rpt_bookmark_sort_order_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_bookmark_created_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_bookmark; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_bookmark IS '报表书签（由 Migration 034 重命名自 rpt_bookmark）';


--
-- Name: erp_rpt_category; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_category (
    id bigint CONSTRAINT rpt_category_id_not_null NOT NULL,
    name character varying(100) CONSTRAINT rpt_category_name_not_null NOT NULL,
    parent_id bigint,
    sort_order integer DEFAULT 0 CONSTRAINT rpt_category_sort_order_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT rpt_category_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_category_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT rpt_category_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_category_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT rpt_category_updated_by_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_category; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_category IS '报表分类（由 Migration 034 重命名自 rpt_category）';


--
-- Name: erp_rpt_chart; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_chart (
    id bigint CONSTRAINT rpt_chart_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_chart_report_id_not_null NOT NULL,
    chart_type character varying(20) DEFAULT 'bar'::character varying CONSTRAINT rpt_chart_chart_type_not_null NOT NULL,
    title character varying(200) DEFAULT ''::character varying CONSTRAINT rpt_chart_title_not_null NOT NULL,
    x_field character varying(200) DEFAULT ''::character varying CONSTRAINT rpt_chart_x_field_not_null NOT NULL,
    y_fields jsonb DEFAULT '[]'::jsonb CONSTRAINT rpt_chart_y_fields_not_null NOT NULL,
    group_field character varying(200),
    options jsonb,
    sort_order integer DEFAULT 0 CONSTRAINT rpt_chart_sort_order_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT rpt_chart_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_chart_created_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_chart; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_chart IS '报表图表配置（由 Migration 034 重命名自 rpt_chart）';


--
-- Name: erp_rpt_execution_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_execution_log (
    id bigint CONSTRAINT rpt_execution_log_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_execution_log_report_id_not_null NOT NULL,
    user_id bigint CONSTRAINT rpt_execution_log_user_id_not_null NOT NULL,
    params jsonb,
    row_count integer DEFAULT 0 CONSTRAINT rpt_execution_log_row_count_not_null NOT NULL,
    duration_ms integer DEFAULT 0 CONSTRAINT rpt_execution_log_duration_ms_not_null NOT NULL,
    is_success boolean DEFAULT true CONSTRAINT rpt_execution_log_is_success_not_null NOT NULL,
    error_message text,
    executed_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_execution_log_executed_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_execution_log; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_execution_log IS '报表执行日志（由 Migration 034 重命名自 rpt_execution_log）';


--
-- Name: erp_rpt_field; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_field (
    id bigint CONSTRAINT rpt_field_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_field_report_id_not_null NOT NULL,
    field_name character varying(200) CONSTRAINT rpt_field_field_name_not_null NOT NULL,
    field_title character varying(200) DEFAULT ''::character varying CONSTRAINT rpt_field_field_title_not_null NOT NULL,
    field_type character varying(50) DEFAULT 'string'::character varying CONSTRAINT rpt_field_field_type_not_null NOT NULL,
    sort_order integer DEFAULT 0 CONSTRAINT rpt_field_sort_order_not_null NOT NULL,
    width integer DEFAULT 0 CONSTRAINT rpt_field_width_not_null NOT NULL,
    align character varying(10) DEFAULT 'left'::character varying CONSTRAINT rpt_field_align_not_null NOT NULL,
    is_display boolean DEFAULT true CONSTRAINT rpt_field_is_display_not_null NOT NULL,
    is_sortable boolean DEFAULT true CONSTRAINT rpt_field_is_sortable_not_null NOT NULL,
    is_filterable boolean DEFAULT false CONSTRAINT rpt_field_is_filterable_not_null NOT NULL,
    is_groupable boolean DEFAULT false CONSTRAINT rpt_field_is_groupable_not_null NOT NULL,
    is_summary boolean DEFAULT false CONSTRAINT rpt_field_is_summary_not_null NOT NULL,
    summary_type character varying(20),
    format_pattern character varying(100),
    is_deleted boolean DEFAULT false CONSTRAINT rpt_field_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_field_created_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_field; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_field IS '报表字段配置（由 Migration 034 重命名自 rpt_field）';


--
-- Name: erp_rpt_field_permission; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_field_permission (
    id bigint CONSTRAINT rpt_field_permission_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_field_permission_report_id_not_null NOT NULL,
    field_name character varying(200) CONSTRAINT rpt_field_permission_field_name_not_null NOT NULL,
    principal_type character varying(10) CONSTRAINT rpt_field_permission_principal_type_not_null NOT NULL,
    principal_id bigint CONSTRAINT rpt_field_permission_principal_id_not_null NOT NULL,
    is_visible boolean DEFAULT true CONSTRAINT rpt_field_permission_is_visible_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_field_permission_created_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_field_permission; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_field_permission IS '报表字段级权限（由 Migration 034 重命名自 rpt_field_permission）';


--
-- Name: erp_rpt_filter; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_filter (
    id bigint CONSTRAINT rpt_filter_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_filter_report_id_not_null NOT NULL,
    field_name character varying(200) CONSTRAINT rpt_filter_field_name_not_null NOT NULL,
    label character varying(200) DEFAULT ''::character varying CONSTRAINT rpt_filter_label_not_null NOT NULL,
    operator character varying(20) DEFAULT 'eq'::character varying CONSTRAINT rpt_filter_operator_not_null NOT NULL,
    default_value text,
    control_type character varying(30) DEFAULT 'text'::character varying CONSTRAINT rpt_filter_control_type_not_null NOT NULL,
    options_query text,
    sort_order integer DEFAULT 0 CONSTRAINT rpt_filter_sort_order_not_null NOT NULL,
    is_required boolean DEFAULT false CONSTRAINT rpt_filter_is_required_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT rpt_filter_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_filter_created_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_filter; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_filter IS '报表筛选条件（由 Migration 034 重命名自 rpt_filter）';


--
-- Name: erp_rpt_permission; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_permission (
    id bigint CONSTRAINT rpt_permission_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_permission_report_id_not_null NOT NULL,
    principal_type character varying(10) CONSTRAINT rpt_permission_principal_type_not_null NOT NULL,
    principal_id bigint CONSTRAINT rpt_permission_principal_id_not_null NOT NULL,
    access_type character varying(20) CONSTRAINT rpt_permission_access_type_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_permission_created_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_permission; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_permission IS '报表权限（由 Migration 034 重命名自 rpt_permission）';


--
-- Name: erp_rpt_pivot_view; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_pivot_view (
    autoid bigint CONSTRAINT rpt_pivot_view_autoid_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_pivot_view_report_id_not_null NOT NULL,
    user_id bigint DEFAULT '-999'::integer CONSTRAINT rpt_pivot_view_user_id_not_null NOT NULL,
    pivot_name character varying(200) DEFAULT '默认格式'::character varying CONSTRAINT rpt_pivot_view_pivot_name_not_null NOT NULL,
    pivot_params text DEFAULT '{}'::text CONSTRAINT rpt_pivot_view_pivot_params_not_null NOT NULL,
    is_last boolean DEFAULT false CONSTRAINT rpt_pivot_view_is_last_not_null NOT NULL,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    is_shared boolean DEFAULT false CONSTRAINT rpt_pivot_view_is_shared_not_null NOT NULL,
    created_by_name character varying(100)
);


--
-- Name: TABLE erp_rpt_pivot_view; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_pivot_view IS '透视表配置（由 Migration 034 重命名自 rpt_pivot_view）';


--
-- Name: COLUMN erp_rpt_pivot_view.is_shared; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_pivot_view.is_shared IS '是否已共享（有定向分享记录）';


--
-- Name: COLUMN erp_rpt_pivot_view.created_by_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_pivot_view.created_by_name IS '创建者姓名（用于共享时显示）';


--
-- Name: erp_rpt_pivot_view_share; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_pivot_view_share (
    autoid bigint CONSTRAINT rpt_pivot_view_share_autoid_not_null NOT NULL,
    pivot_view_id bigint CONSTRAINT rpt_pivot_view_share_pivot_view_id_not_null NOT NULL,
    target_type character varying(20) CONSTRAINT rpt_pivot_view_share_target_type_not_null NOT NULL,
    target_id bigint CONSTRAINT rpt_pivot_view_share_target_id_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_pivot_view_share_created_at_not_null NOT NULL,
    CONSTRAINT rpt_pivot_view_share_target_type_check CHECK (((target_type)::text = ANY (ARRAY[('user'::character varying)::text, ('role'::character varying)::text])))
);


--
-- Name: TABLE erp_rpt_pivot_view_share; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_pivot_view_share IS '透视表共享目标（由 Migration 034 重命名自 rpt_pivot_view_share）';


--
-- Name: COLUMN erp_rpt_pivot_view_share.pivot_view_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_pivot_view_share.pivot_view_id IS '透视表配置ID';


--
-- Name: COLUMN erp_rpt_pivot_view_share.target_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_pivot_view_share.target_type IS '共享目标类型：user=指定用户，role=指定角色';


--
-- Name: COLUMN erp_rpt_pivot_view_share.target_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_pivot_view_share.target_id IS '共享目标ID（用户ID或角色ID）';


--
-- Name: erp_rpt_report; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_report (
    id bigint CONSTRAINT rpt_report_id_not_null NOT NULL,
    name character varying(200) CONSTRAINT rpt_report_name_not_null NOT NULL,
    title character varying(500) DEFAULT ''::character varying CONSTRAINT rpt_report_title_not_null NOT NULL,
    description text,
    category_id bigint,
    query_type character varying(20) DEFAULT 'sql'::character varying CONSTRAINT rpt_report_query_type_not_null NOT NULL,
    query_text text DEFAULT ''::text CONSTRAINT rpt_report_query_text_not_null NOT NULL,
    query_datasource character varying(50) DEFAULT 'main'::character varying CONSTRAINT rpt_report_query_datasource_not_null NOT NULL,
    is_system boolean DEFAULT false CONSTRAINT rpt_report_is_system_not_null NOT NULL,
    status character varying(20) DEFAULT 'draft'::character varying CONSTRAINT rpt_report_status_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT rpt_report_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_report_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT rpt_report_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_report_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT rpt_report_updated_by_not_null NOT NULL,
    default_tab character varying(20) DEFAULT 'sql'::character varying NOT NULL
);


--
-- Name: TABLE erp_rpt_report; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_report IS '报表定义（由 Migration 034 重命名自 rpt_report）';


--
-- Name: erp_rpt_sort; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_sort (
    id bigint CONSTRAINT rpt_sort_id_not_null NOT NULL,
    report_id bigint CONSTRAINT rpt_sort_report_id_not_null NOT NULL,
    field_name character varying(200) CONSTRAINT rpt_sort_field_name_not_null NOT NULL,
    direction character varying(4) DEFAULT 'asc'::character varying CONSTRAINT rpt_sort_direction_not_null NOT NULL,
    sort_order integer DEFAULT 0 CONSTRAINT rpt_sort_sort_order_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_sort_created_at_not_null NOT NULL
);


--
-- Name: TABLE erp_rpt_sort; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_sort IS '报表排序配置（由 Migration 034 重命名自 rpt_sort）';


--
-- Name: erp_rpt_table_view; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_table_view (
    autoid bigint NOT NULL,
    report_id bigint NOT NULL,
    user_id bigint DEFAULT 0 NOT NULL,
    view_name character varying(200) NOT NULL,
    view_params text DEFAULT '{}'::text NOT NULL,
    is_last boolean DEFAULT false NOT NULL,
    is_shared boolean DEFAULT false NOT NULL,
    created_by_name character varying(100),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE erp_rpt_table_view; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_table_view IS '报表数据表视图格式配置（列顺序/宽度/可见性/冻结/排序等）';


--
-- Name: COLUMN erp_rpt_table_view.autoid; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.autoid IS '主键';


--
-- Name: COLUMN erp_rpt_table_view.report_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.report_id IS '关联报表ID';


--
-- Name: COLUMN erp_rpt_table_view.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.user_id IS '创建用户ID（-999为系统缺省）';


--
-- Name: COLUMN erp_rpt_table_view.view_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.view_name IS '视图名称';


--
-- Name: COLUMN erp_rpt_table_view.view_params; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.view_params IS '视图配置JSON（列顺序/宽度/可见性/冻结/排序等）';


--
-- Name: COLUMN erp_rpt_table_view.is_last; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.is_last IS '是否为最后使用的配置';


--
-- Name: COLUMN erp_rpt_table_view.is_shared; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.is_shared IS '是否已共享给他人';


--
-- Name: COLUMN erp_rpt_table_view.created_by_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.created_by_name IS '创建人显示名';


--
-- Name: COLUMN erp_rpt_table_view.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.created_at IS '创建时间';


--
-- Name: COLUMN erp_rpt_table_view.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view.updated_at IS '更新时间';


--
-- Name: erp_rpt_table_view_autoid_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.erp_rpt_table_view_autoid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: erp_rpt_table_view_autoid_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.erp_rpt_table_view_autoid_seq OWNED BY public.erp_rpt_table_view.autoid;


--
-- Name: erp_rpt_table_view_share; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_rpt_table_view_share (
    autoid bigint NOT NULL,
    view_id bigint NOT NULL,
    target_type character varying(20) NOT NULL,
    target_id bigint NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT erp_rpt_table_view_share_target_type_check CHECK (((target_type)::text = ANY (ARRAY[('user'::character varying)::text, ('role'::character varying)::text])))
);


--
-- Name: TABLE erp_rpt_table_view_share; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_rpt_table_view_share IS '报表数据表视图共享目标';


--
-- Name: COLUMN erp_rpt_table_view_share.autoid; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view_share.autoid IS '主键';


--
-- Name: COLUMN erp_rpt_table_view_share.view_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view_share.view_id IS '关联视图配置ID';


--
-- Name: COLUMN erp_rpt_table_view_share.target_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view_share.target_type IS '共享目标类型：user(用户)/role(角色)';


--
-- Name: COLUMN erp_rpt_table_view_share.target_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view_share.target_id IS '共享目标ID';


--
-- Name: COLUMN erp_rpt_table_view_share.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_rpt_table_view_share.created_at IS '创建时间';


--
-- Name: erp_rpt_table_view_share_autoid_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.erp_rpt_table_view_share_autoid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: erp_rpt_table_view_share_autoid_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.erp_rpt_table_view_share_autoid_seq OWNED BY public.erp_rpt_table_view_share.autoid;


--
-- Name: erp_settings_datasource; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_settings_datasource (
    id bigint CONSTRAINT rpt_datasource_id_not_null NOT NULL,
    name character varying(100) CONSTRAINT rpt_datasource_name_not_null NOT NULL,
    display_name character varying(200) DEFAULT ''::character varying CONSTRAINT rpt_datasource_display_name_not_null NOT NULL,
    db_type character varying(20) CONSTRAINT rpt_datasource_db_type_not_null NOT NULL,
    connection_string text CONSTRAINT rpt_datasource_connection_string_not_null NOT NULL,
    description text,
    sort_order integer DEFAULT 0 CONSTRAINT rpt_datasource_sort_order_not_null NOT NULL,
    is_enabled boolean DEFAULT true CONSTRAINT rpt_datasource_is_enabled_not_null NOT NULL,
    is_deleted boolean DEFAULT false CONSTRAINT rpt_datasource_is_deleted_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_datasource_created_at_not_null NOT NULL,
    created_by bigint DEFAULT 0 CONSTRAINT rpt_datasource_created_by_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_datasource_updated_at_not_null NOT NULL,
    updated_by bigint DEFAULT 0 CONSTRAINT rpt_datasource_updated_by_not_null NOT NULL
);


--
-- Name: TABLE erp_settings_datasource; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_settings_datasource IS 'ERP设置-数据源配置（由 Migration 039 重命名自 erp_rpt_datasource）';


--
-- Name: COLUMN erp_settings_datasource.display_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_settings_datasource.display_name IS '鏄剧ず鍚嶇О';


--
-- Name: COLUMN erp_settings_datasource.db_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_settings_datasource.db_type IS '鏁版嵁搴撶被鍨嬶細postgresql / sqlserver';


--
-- Name: erp_settings_datasource_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.erp_settings_datasource_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: erp_settings_datasource_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.erp_settings_datasource_id_seq OWNED BY public.erp_settings_datasource.id;


--
-- Name: erp_settings_salesperson_map; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_settings_salesperson_map (
    employee_id bigint CONSTRAINT rpt_salesperson_map_employee_id_not_null NOT NULL,
    salesperson_code character varying(50) CONSTRAINT rpt_salesperson_map_salesperson_code_not_null NOT NULL,
    salesperson_name character varying(100),
    created_at timestamp with time zone DEFAULT now() CONSTRAINT rpt_salesperson_map_created_at_not_null NOT NULL,
    type character varying(20) DEFAULT 'salesperson'::character varying CONSTRAINT rpt_salesperson_map_type_not_null NOT NULL
);


--
-- Name: TABLE erp_settings_salesperson_map; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_settings_salesperson_map IS 'ERP设置-员工业务员映射表（由 Migration 039 重命名自 erp_rpt_salesperson_map）';


--
-- Name: COLUMN erp_settings_salesperson_map.employee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_settings_salesperson_map.employee_id IS '系统员工ID';


--
-- Name: COLUMN erp_settings_salesperson_map.salesperson_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_settings_salesperson_map.salesperson_code IS 'ERP业务员编码（对应U8 Person.cPersonCode）';


--
-- Name: COLUMN erp_settings_salesperson_map.salesperson_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_settings_salesperson_map.salesperson_name IS '业务员名称（冗余，方便查看）';


--
-- Name: COLUMN erp_settings_salesperson_map.type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_settings_salesperson_map.type IS '类型：salesperson=业务员（受限），supervisor=主管（不受限）';


--
-- Name: erp_vouch_modify_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_vouch_modify_logs (
    id bigint NOT NULL,
    vouch_type character varying(20) NOT NULL,
    vouch_id bigint NOT NULL,
    vouch_code character varying(100) NOT NULL,
    field_name character varying(50) NOT NULL,
    old_value text,
    new_value text,
    operator_id bigint NOT NULL,
    operator_name character varying(100) NOT NULL,
    operate_at timestamp with time zone DEFAULT now() NOT NULL,
    status character varying(20) DEFAULT 'SUCCESS'::character varying NOT NULL,
    error_msg text,
    CONSTRAINT erp_vouch_modify_logs_status_check CHECK (((status)::text = ANY (ARRAY[('SUCCESS'::character varying)::text, ('FAILED'::character varying)::text]))),
    CONSTRAINT erp_vouch_modify_logs_vouch_type_check CHECK (((vouch_type)::text = ANY (ARRAY[('order'::character varying)::text, ('dispatch'::character varying)::text])))
);


--
-- Name: TABLE erp_vouch_modify_logs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.erp_vouch_modify_logs IS 'ERP单据修改操作日志';


--
-- Name: COLUMN erp_vouch_modify_logs.vouch_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_vouch_modify_logs.vouch_id IS '单据ID (soid / dlid)';


--
-- Name: COLUMN erp_vouch_modify_logs.vouch_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_vouch_modify_logs.vouch_code IS '单据编号 (cSOCode / cDLCode)';


--
-- Name: COLUMN erp_vouch_modify_logs.field_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_vouch_modify_logs.field_name IS '修改的字段名';


--
-- Name: COLUMN erp_vouch_modify_logs.status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.erp_vouch_modify_logs.status IS '操作状态: SUCCESS=成功, FAILED=失败';


--
-- Name: erp_vouch_modify_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.erp_vouch_modify_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: erp_vouch_modify_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.erp_vouch_modify_logs_id_seq OWNED BY public.erp_vouch_modify_logs.id;


--
-- Name: rpt_bookmark_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_bookmark_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_bookmark_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_bookmark_id_seq OWNED BY public.erp_rpt_bookmark.id;


--
-- Name: rpt_category_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_category_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_category_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_category_id_seq OWNED BY public.erp_rpt_category.id;


--
-- Name: rpt_chart_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_chart_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_chart_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_chart_id_seq OWNED BY public.erp_rpt_chart.id;


--
-- Name: rpt_execution_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_execution_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_execution_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_execution_log_id_seq OWNED BY public.erp_rpt_execution_log.id;


--
-- Name: rpt_field_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_field_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_field_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_field_id_seq OWNED BY public.erp_rpt_field.id;


--
-- Name: rpt_field_permission_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_field_permission_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_field_permission_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_field_permission_id_seq OWNED BY public.erp_rpt_field_permission.id;


--
-- Name: rpt_filter_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_filter_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_filter_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_filter_id_seq OWNED BY public.erp_rpt_filter.id;


--
-- Name: rpt_permission_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_permission_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_permission_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_permission_id_seq OWNED BY public.erp_rpt_permission.id;


--
-- Name: rpt_pivot_view_autoid_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_pivot_view_autoid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_pivot_view_autoid_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_pivot_view_autoid_seq OWNED BY public.erp_rpt_pivot_view.autoid;


--
-- Name: rpt_pivot_view_share_autoid_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_pivot_view_share_autoid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_pivot_view_share_autoid_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_pivot_view_share_autoid_seq OWNED BY public.erp_rpt_pivot_view_share.autoid;


--
-- Name: rpt_report_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_report_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_report_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_report_id_seq OWNED BY public.erp_rpt_report.id;


--
-- Name: rpt_sort_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rpt_sort_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rpt_sort_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rpt_sort_id_seq OWNED BY public.erp_rpt_sort.id;


--
-- Name: erp_rpt_bookmark id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_bookmark ALTER COLUMN id SET DEFAULT nextval('public.rpt_bookmark_id_seq'::regclass);


--
-- Name: erp_rpt_category id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_category ALTER COLUMN id SET DEFAULT nextval('public.rpt_category_id_seq'::regclass);


--
-- Name: erp_rpt_chart id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_chart ALTER COLUMN id SET DEFAULT nextval('public.rpt_chart_id_seq'::regclass);


--
-- Name: erp_rpt_execution_log id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_execution_log ALTER COLUMN id SET DEFAULT nextval('public.rpt_execution_log_id_seq'::regclass);


--
-- Name: erp_rpt_field id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_field ALTER COLUMN id SET DEFAULT nextval('public.rpt_field_id_seq'::regclass);


--
-- Name: erp_rpt_field_permission id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_field_permission ALTER COLUMN id SET DEFAULT nextval('public.rpt_field_permission_id_seq'::regclass);


--
-- Name: erp_rpt_filter id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_filter ALTER COLUMN id SET DEFAULT nextval('public.rpt_filter_id_seq'::regclass);


--
-- Name: erp_rpt_permission id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_permission ALTER COLUMN id SET DEFAULT nextval('public.rpt_permission_id_seq'::regclass);


--
-- Name: erp_rpt_pivot_view autoid; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view ALTER COLUMN autoid SET DEFAULT nextval('public.rpt_pivot_view_autoid_seq'::regclass);


--
-- Name: erp_rpt_pivot_view_share autoid; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view_share ALTER COLUMN autoid SET DEFAULT nextval('public.rpt_pivot_view_share_autoid_seq'::regclass);


--
-- Name: erp_rpt_report id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_report ALTER COLUMN id SET DEFAULT nextval('public.rpt_report_id_seq'::regclass);


--
-- Name: erp_rpt_sort id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_sort ALTER COLUMN id SET DEFAULT nextval('public.rpt_sort_id_seq'::regclass);


--
-- Name: erp_rpt_table_view autoid; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_table_view ALTER COLUMN autoid SET DEFAULT nextval('public.erp_rpt_table_view_autoid_seq'::regclass);


--
-- Name: erp_rpt_table_view_share autoid; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_table_view_share ALTER COLUMN autoid SET DEFAULT nextval('public.erp_rpt_table_view_share_autoid_seq'::regclass);


--
-- Name: erp_settings_datasource id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_settings_datasource ALTER COLUMN id SET DEFAULT nextval('public.erp_settings_datasource_id_seq'::regclass);


--
-- Name: erp_vouch_modify_logs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_vouch_modify_logs ALTER COLUMN id SET DEFAULT nextval('public.erp_vouch_modify_logs_id_seq'::regclass);


--
-- Data for Name: erp_rpt_bookmark; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_bookmark (id, user_id, report_id, sort_order, created_at) FROM stdin;
\.


--
-- Data for Name: erp_rpt_category; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_category (id, name, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
1	销售	\N	10	f	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
2	采购	\N	20	f	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
3	库存	\N	30	f	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
4	应收	\N	40	f	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
5	明细表	\N	10	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
6	汇总表	\N	20	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
8	销售-汇总表	1	8	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
7	销售-明细表	1	7	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
9	采购-明细表	2	9	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
10	采购-汇总表	2	10	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
11	库存-明细表	3	11	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
12	库存-汇总表	3	12	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
14	应收-汇总表	4	14	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
13	应收-明细表	4	13	t	2026-06-05 18:01:12.77891+08	0	2026-06-05 18:01:12.77891+08	0
\.


--
-- Data for Name: erp_rpt_chart; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_chart (id, report_id, chart_type, title, x_field, y_fields, group_field, options, sort_order, is_deleted, created_at) FROM stdin;
30	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["存货编码", "存货名称", "存货型号", "数量", "单据编号"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "53", "54", "1101", "null"]}, "inclusions": {"仓库编码": ["51"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["51"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
95	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:33.225282+08
79	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:02.400078+08
27	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
49	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-08 12:51:59.238568+08
177	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 13:18:13.762893+08
178	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 13:44:36.85065+08
179	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 13:50:36.195191+08
212	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:05:36.998057+08
97	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:01:24.192871+08
77	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:02.400078+08
111	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "孙许铭", "张昊昊", "张枭", "徐飞", "王加壮", "田银堂", "艾全", "苏月军", "范哲", "董富海", "齐腾飞"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品", "铜版纸"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
131	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:23.188314+08
135	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:23.188314+08
34	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
94	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:33.225282+08
32	30002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["结存金额"], "menuLimit": 200, "exclusions": {"日期": ["2025-05-27T00:00:00", "2025-06-01T00:00:00"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "53", "54", "1101", "null"]}, "inclusions": {"日期": ["2025-05-01T00:00:00", "2025-05-04T00:00:00", "2025-05-06T00:00:00", "2025-05-07T00:00:00", "2025-05-08T00:00:00", "2025-05-09T00:00:00", "2025-05-10T00:00:00", "2025-05-12T00:00:00", "2025-05-13T00:00:00", "2025-05-14T00:00:00", "2025-05-15T00:00:00", "2025-05-16T00:00:00", "2025-05-17T00:00:00", "2025-05-19T00:00:00", "2025-05-20T00:00:00", "2025-05-21T00:00:00", "2025-05-22T00:00:00", "2025-05-23T00:00:00", "2025-05-24T00:00:00", "2025-05-26T00:00:00", "2025-06-08T00:00:00", "null"], "仓库编码": ["51"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2025-05-01T00:00:00", "2025-05-04T00:00:00", "2025-05-06T00:00:00", "2025-05-07T00:00:00", "2025-05-08T00:00:00", "2025-05-09T00:00:00", "2025-05-10T00:00:00", "2025-05-12T00:00:00", "2025-05-13T00:00:00", "2025-05-14T00:00:00", "2025-05-15T00:00:00", "2025-05-16T00:00:00", "2025-05-17T00:00:00", "2025-05-19T00:00:00", "2025-05-20T00:00:00", "2025-05-21T00:00:00", "2025-05-22T00:00:00", "2025-05-23T00:00:00", "2025-05-24T00:00:00", "2025-05-26T00:00:00", "2025-06-08T00:00:00", "null"], "仓库编码": ["51"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
133	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:23.188314+08
96	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:33.225282+08
14	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "李健", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚太复印纸", "亚龙传真纸类", "亚龙包装箱包装箱", "亚龙复印纸", "亚龙工程纸", "亚龙打印纸", "双胶纸", "国纸联打印纸", "弃用产品", "彩色复印纸", "折扣", "收银纸类", "生活用品", "生活用纸", "金盛打印纸", "金胜浦复印纸"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
7	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
24	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
31	30002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2025-06-01T00:00:00", "2025-06-08T00:00:00"], "单据来源": ["库存", "期初", "调拨", "采购订单"]}, "inclusions": {"日期": ["2025-05-01T00:00:00", "2025-05-04T00:00:00", "2025-05-06T00:00:00", "2025-05-07T00:00:00", "2025-05-08T00:00:00", "2025-05-09T00:00:00", "2025-05-10T00:00:00", "2025-05-12T00:00:00", "2025-05-13T00:00:00", "2025-05-14T00:00:00", "2025-05-15T00:00:00", "2025-05-16T00:00:00", "2025-05-17T00:00:00", "2025-05-19T00:00:00", "2025-05-20T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2025-05-01T00:00:00", "2025-05-04T00:00:00", "2025-05-06T00:00:00", "2025-05-07T00:00:00", "2025-05-08T00:00:00", "2025-05-09T00:00:00", "2025-05-10T00:00:00", "2025-05-12T00:00:00", "2025-05-13T00:00:00", "2025-05-14T00:00:00", "2025-05-15T00:00:00", "2025-05-16T00:00:00", "2025-05-17T00:00:00", "2025-05-19T00:00:00", "2025-05-20T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
80	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:02.400078+08
81	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:02.400078+08
82	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:54.726734+08
102	2	table	仓库发货量		[]	\N	{"cols": ["年", "月"], "rows": ["仓库", "存货分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"仓库": ["null", "传真纸仓库", "次品仓库"]}, "inclusions": {"仓库": ["亚龙图纸仓库", "亚龙复印纸仓库", "亚龙打印纸仓库", "国纸联复印纸库", "国纸联打印纸库", "旗舰办公耗材仓库", "生活用纸仓库"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库": ["亚龙图纸仓库", "亚龙复印纸仓库", "亚龙打印纸仓库", "国纸联复印纸库", "国纸联打印纸库", "旗舰办公耗材仓库", "生活用纸仓库"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
33	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
28	10002	table	上次查询		[]	\N	{"cols": [], "rows": ["cWhName"], "vals": ["Cost"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
83	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:54.726734+08
85	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:54.726734+08
86	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:54.726734+08
118	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["刘见", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
37	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
39	30004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
73	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:53:44.596552+08
38	30003	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
87	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:15.903893+08
70	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:42:02.753371+08
45	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
71	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:42:02.753371+08
46	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库编码": ["0106", "0302", "51", "53", "55", "61", "5501", "5504", "5505"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
105	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
108	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
67	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:42:02.753371+08
78	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:02.400078+08
90	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:15.903893+08
91	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:15.903893+08
115	2	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库"], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
51	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-08 16:35:46.760112+08
52	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-08 16:40:19.35884+08
53	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-08 16:40:40.842467+08
69	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:42:02.753371+08
98	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:01:24.192871+08
99	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:01:24.192871+08
100	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:01:24.192871+08
101	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:01:24.192871+08
200	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:31:54.04585+08
72	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:53:44.596552+08
40	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"单据来源": ["库存", "期初", "盘点", "调拨", "采购订单"]}, "inclusions": {"单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
119	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
122	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
197	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:31:11.425024+08
199	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:31:54.04585+08
15	2	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库"], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
35	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
74	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:53:44.596552+08
134	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:23.188314+08
19	3	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"地区": ["临沂市", "威海市", "德州市", "日照市", "枣庄市", "泰安市", "济宁市", "淄博市", "滨州市", "潍坊市", "烟台市", "聊城市", "莱芜市", "菏泽市", "郑州市", "青岛市"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "收银纸", "旗舰办公耗材类", "生活用品类", "金华盛打印纸", "金胜浦产品"]}, "inclusions": {"地区": ["东营市"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"地区": ["东营市"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
121	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
92	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:33.225282+08
93	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:33.225282+08
204	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:56:02.607763+08
170	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 17:27:51.230203+08
76	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:53:44.596552+08
169	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 13:16:14.026065+08
132	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:23.188314+08
36	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
174	10002	table	上次查询		[]	\N	{"cols": [], "rows": ["cWhName"], "vals": ["Cost"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 17:27:51.230203+08
192	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:44.973083+08
193	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54", "null"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:44.973083+08
130	20002	table	上次查询		[]	\N	{"cols": [], "rows": ["年月"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"年月": ["2012-1", "2012-2", "2012-3", "2012-4", "2012-5", "2012-6", "2012-7", "2012-8", "2012-9", "2012-10", "2012-11", "2012-12", "2013-1", "2013-2", "2013-3", "2013-4", "2013-5", "2013-6", "2013-7", "2013-8", "2013-9", "2013-10", "2013-11", "2013-12", "2014-1", "2014-2", "2014-3", "2014-4", "2014-5", "2014-6", "2014-7", "2014-8", "2014-9", "2014-10", "2014-11", "2014-12", "2015-1", "2015-2", "2015-3", "2015-4", "2015-5", "2015-6", "2015-7", "2015-8", "2015-9", "2015-10", "2015-11", "2015-12", "2016-1", "2016-2", "2016-3", "2016-4", "2016-5", "2016-9", "2016-10", "2016-11", "2016-12", "2017-1", "2017-2", "2017-3", "2017-4", "2017-5", "2017-6", "2017-7", "2017-8", "2017-9", "2017-10", "2017-11", "2017-12", "2018-1"]}, "inclusions": {"年月": ["2016-6", "2016-7", "2016-8"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"年月": ["2016-6", "2016-7", "2016-8"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:06.852037+08
140	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库编码": ["0106", "0302", "51", "53", "55", "61", "5501", "5504", "5505"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:43:56.388044+08
175	30004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 11:41:36.781744+08
176	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 13:16:21.066317+08
158	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:17.54571+08
141	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库名称": ["厂家仓库"], "仓库编码": ["51"]}, "inclusions": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:43:56.388044+08
84	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:54:54.726734+08
186	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:09.463658+08
187	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:09.463658+08
48	40005	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
143	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库编码": ["0106", "0302", "51", "53", "55", "61", "5501", "5504", "5505"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:45:04.235179+08
50	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-08 12:52:11.91517+08
75	30002	table	成本单间		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:53:44.596552+08
188	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {"日期": ["2017-02-01T00:00:00", "2017-02-06T00:00:00", "2017-02-07T00:00:00", "2017-02-08T00:00:00", "2017-02-09T00:00:00", "2017-02-10T00:00:00", "2017-02-11T00:00:00", "2017-02-13T00:00:00", "2017-02-14T00:00:00", "2017-02-15T00:00:00", "2017-02-16T00:00:00", "2017-02-17T00:00:00", "2017-02-18T00:00:00", "2017-02-20T00:00:00", "2017-02-21T00:00:00", "2017-02-22T00:00:00", "2017-02-23T00:00:00", "2017-02-24T00:00:00"]}, "inclusions": {"日期": ["2017-02-25T00:00:00"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2017-02-25T00:00:00"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:09.463658+08
194	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:44.973083+08
151	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:46:58.893501+08
152	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:46:58.893501+08
145	40005	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:45:04.235179+08
148	40005	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:45:20.37691+08
149	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:46:35.966377+08
189	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:09.463658+08
190	10002	table	上次查询		[]	\N	{"cols": [], "rows": ["cWhName"], "vals": ["Cost"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:09.463658+08
124	2	table	上次查询		[]	\N	{"cols": ["月", "年"], "rows": ["客户简称", "存货分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货分类": ["APP晴空蓝复印纸", "三星旗舰复印纸", "小钢炮彩色复印纸", "生活类"]}, "inclusions": {"存货分类": ["二星旗舰复印纸", "未来世界复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货分类": ["二星旗舰复印纸", "未来世界复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
61	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:17:51.032185+08
213	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:05:46.642336+08
159	10002	table	上次查询		[]	\N	{"cols": [], "rows": ["cWhName"], "vals": ["Cost"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:17.54571+08
153	30003	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:49:08.889715+08
180	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 14:02:21.270832+08
68	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:42:02.753371+08
166	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 10:12:32.539774+08
181	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 14:03:04.36197+08
155	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:17.54571+08
156	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:17.54571+08
165	30004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:58.094505+08
154	30003	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:49:20.225169+08
182	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 14:05:18.360467+08
183	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 14:07:07.448559+08
42	30006	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101", "null"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101", "null"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
1	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
54	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-08 17:13:38.866472+08
231	1	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 11:06:07.056201+08
29	20002	table	上次查询		[]	\N	{"cols": [], "rows": ["年月"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"年月": ["2012-1", "2012-2", "2012-3", "2012-4", "2012-5", "2012-6", "2012-7", "2012-8", "2012-9", "2012-10", "2012-11", "2012-12", "2013-1", "2013-2", "2013-3", "2013-4", "2013-5", "2013-6", "2013-7", "2013-8", "2013-9", "2013-10", "2013-11", "2013-12", "2014-1", "2014-2", "2014-3", "2014-4", "2014-5", "2014-6", "2014-7", "2014-8", "2014-9", "2014-10", "2014-11", "2014-12", "2015-1", "2015-2", "2015-3", "2015-4", "2015-5", "2015-6", "2015-7", "2015-8", "2015-9", "2015-10", "2015-11", "2015-12", "2016-1", "2016-2", "2016-3", "2016-4", "2016-5", "2016-9", "2016-10", "2016-11", "2016-12", "2017-1", "2017-2", "2017-3", "2017-4", "2017-5", "2017-6", "2017-7", "2017-8", "2017-9", "2017-10", "2017-11", "2017-12", "2018-1"]}, "inclusions": {"年月": ["2016-6", "2016-7", "2016-8"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"年月": ["2016-6", "2016-7", "2016-8"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
205	20002	table	上次查询		[]	\N	{"cols": [], "rows": ["年月"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"年月": ["2012-1", "2012-2", "2012-3", "2012-4", "2012-5", "2012-6", "2012-7", "2012-8", "2012-9", "2012-10", "2012-11", "2012-12", "2013-1", "2013-2", "2013-3", "2013-4", "2013-5", "2013-6", "2013-7", "2013-8", "2013-9", "2013-10", "2013-11", "2013-12", "2014-1", "2014-2", "2014-3", "2014-4", "2014-5", "2014-6", "2014-7", "2014-8", "2014-9", "2014-10", "2014-11", "2014-12", "2015-1", "2015-2", "2015-3", "2015-4", "2015-5", "2015-6", "2015-7", "2015-8", "2015-9", "2015-10", "2015-11", "2015-12", "2016-1", "2016-2", "2016-3", "2016-4", "2016-5", "2016-9", "2016-10", "2016-11", "2016-12", "2017-1", "2017-2", "2017-3", "2017-4", "2017-5", "2017-6", "2017-7", "2017-8", "2017-9", "2017-10", "2017-11", "2017-12", "2018-1"]}, "inclusions": {"年月": ["2016-6", "2016-7", "2016-8"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"年月": ["2016-6", "2016-7", "2016-8"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 21:23:10.117584+08
215	20002	table	上次查询		[]	\N	{"cols": [], "rows": ["年月"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"年月": ["2012-1", "2012-2", "2012-3", "2012-4", "2012-5", "2012-6", "2012-7", "2012-8", "2012-9", "2012-10", "2012-11", "2012-12", "2013-1", "2013-2", "2013-3", "2013-4", "2013-5", "2013-6", "2013-7", "2013-8", "2013-9", "2013-10", "2013-11", "2013-12", "2014-1", "2014-2", "2014-3", "2014-4", "2014-5", "2014-6", "2014-7", "2014-8", "2014-9", "2014-10", "2014-11", "2014-12", "2015-1", "2015-2", "2015-3", "2015-4", "2015-5", "2015-6", "2015-7", "2015-8", "2015-9", "2015-10", "2015-11", "2015-12", "2016-1", "2016-2", "2016-3", "2016-4", "2016-5", "2016-9", "2016-10", "2016-11", "2016-12", "2017-1", "2017-2", "2017-3", "2017-4", "2017-5", "2017-6", "2017-7", "2017-8", "2017-9", "2017-10", "2017-11", "2017-12", "2018-1"]}, "inclusions": {"年月": ["2016-6", "2016-7", "2016-8"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"年月": ["2016-6", "2016-7", "2016-8"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:06:07.143067+08
44	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
150	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:46:35.966377+08
201	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:46:50.618099+08
202	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:46:50.618099+08
203	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:48:25.355091+08
216	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:08.552179+08
25	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {"日期": ["2017-02-01T00:00:00", "2017-02-06T00:00:00", "2017-02-07T00:00:00", "2017-02-08T00:00:00", "2017-02-09T00:00:00", "2017-02-10T00:00:00", "2017-02-11T00:00:00", "2017-02-13T00:00:00", "2017-02-14T00:00:00", "2017-02-15T00:00:00", "2017-02-16T00:00:00", "2017-02-17T00:00:00", "2017-02-18T00:00:00", "2017-02-20T00:00:00", "2017-02-21T00:00:00", "2017-02-22T00:00:00", "2017-02-23T00:00:00", "2017-02-24T00:00:00"]}, "inclusions": {"日期": ["2017-02-25T00:00:00"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2017-02-25T00:00:00"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
26	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
171	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 17:27:51.230203+08
172	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {"日期": ["2017-02-01T00:00:00", "2017-02-06T00:00:00", "2017-02-07T00:00:00", "2017-02-08T00:00:00", "2017-02-09T00:00:00", "2017-02-10T00:00:00", "2017-02-11T00:00:00", "2017-02-13T00:00:00", "2017-02-14T00:00:00", "2017-02-15T00:00:00", "2017-02-16T00:00:00", "2017-02-17T00:00:00", "2017-02-18T00:00:00", "2017-02-20T00:00:00", "2017-02-21T00:00:00", "2017-02-22T00:00:00", "2017-02-23T00:00:00", "2017-02-24T00:00:00"]}, "inclusions": {"日期": ["2017-02-25T00:00:00"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2017-02-25T00:00:00"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 17:27:51.230203+08
173	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 17:27:51.230203+08
157	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {"日期": ["2017-02-01T00:00:00", "2017-02-06T00:00:00", "2017-02-07T00:00:00", "2017-02-08T00:00:00", "2017-02-09T00:00:00", "2017-02-10T00:00:00", "2017-02-11T00:00:00", "2017-02-13T00:00:00", "2017-02-14T00:00:00", "2017-02-15T00:00:00", "2017-02-16T00:00:00", "2017-02-17T00:00:00", "2017-02-18T00:00:00", "2017-02-20T00:00:00", "2017-02-21T00:00:00", "2017-02-22T00:00:00", "2017-02-23T00:00:00", "2017-02-24T00:00:00"]}, "inclusions": {"日期": ["2017-02-25T00:00:00"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2017-02-25T00:00:00"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:17.54571+08
160	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:32.808076+08
161	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:32.808076+08
198	40004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:31:11.425024+08
162	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {"日期": ["2017-02-01T00:00:00", "2017-02-06T00:00:00", "2017-02-07T00:00:00", "2017-02-08T00:00:00", "2017-02-09T00:00:00", "2017-02-10T00:00:00", "2017-02-11T00:00:00", "2017-02-13T00:00:00", "2017-02-14T00:00:00", "2017-02-15T00:00:00", "2017-02-16T00:00:00", "2017-02-17T00:00:00", "2017-02-18T00:00:00", "2017-02-20T00:00:00", "2017-02-21T00:00:00", "2017-02-22T00:00:00", "2017-02-23T00:00:00", "2017-02-24T00:00:00"]}, "inclusions": {"日期": ["2017-02-25T00:00:00"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2017-02-25T00:00:00"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:32.808076+08
163	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:32.808076+08
164	10002	table	上次查询		[]	\N	{"cols": [], "rows": ["cWhName"], "vals": ["Cost"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:50:32.808076+08
217	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:15.306969+08
218	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:15.306969+08
219	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {"日期": ["2017-02-01T00:00:00", "2017-02-06T00:00:00", "2017-02-07T00:00:00", "2017-02-08T00:00:00", "2017-02-09T00:00:00", "2017-02-10T00:00:00", "2017-02-11T00:00:00", "2017-02-13T00:00:00", "2017-02-14T00:00:00", "2017-02-15T00:00:00", "2017-02-16T00:00:00", "2017-02-17T00:00:00", "2017-02-18T00:00:00", "2017-02-20T00:00:00", "2017-02-21T00:00:00", "2017-02-22T00:00:00", "2017-02-23T00:00:00", "2017-02-24T00:00:00"]}, "inclusions": {"日期": ["2017-02-25T00:00:00"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2017-02-25T00:00:00"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:15.306969+08
136	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"单据来源": ["库存", "期初", "盘点", "调拨", "采购订单"]}, "inclusions": {"单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:45.237579+08
138	30006	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "54"]}, "inclusions": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101", "null"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "1101", "null"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:45.237579+08
220	10002	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:15.306969+08
88	30002	table	最新成本		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["53"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:15.903893+08
221	10002	table	上次查询		[]	\N	{"cols": [], "rows": ["cWhName"], "vals": ["Cost"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:15.306969+08
225	30004	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:08:04.412237+08
89	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:55:15.903893+08
47	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库名称": ["厂家仓库"], "仓库编码": ["51"]}, "inclusions": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
142	40005	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:43:56.388044+08
144	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库名称": ["厂家仓库"], "仓库编码": ["51"]}, "inclusions": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:45:04.235179+08
146	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库编码": ["0106", "0302", "51", "53", "55", "61", "5501", "5504", "5505"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:45:20.37691+08
147	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库名称": ["厂家仓库"], "仓库编码": ["51"]}, "inclusions": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:45:20.37691+08
222	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库编码": ["0106", "0302", "51", "53", "55", "61", "5501", "5504", "5505"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:21.501422+08
191	30002	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:44.973083+08
195	30002	table	新格式		[]	\N	{"cols": [], "rows": ["仓库编码", "存货编码", "存货名称", "存货型号", "成本单价"], "vals": ["成本计算"], "menuLimit": 200, "exclusions": {"仓库编码": ["51", "53", "null"]}, "inclusions": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库编码": ["0101", "0102", "0103", "0104", "0105", "0201", "0202", "0301", "0401", "05", "06", "07", "08", "0901", "0902", "49", "50", "52", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:44.973083+08
223	40005	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库编码"], "vals": ["期末金额"], "menuLimit": 200, "exclusions": {"仓库名称": ["厂家仓库"], "仓库编码": ["51"]}, "inclusions": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库名称": ["hsy库", "亚太复印纸仓库", "亚龙图纸仓库", "亚龙复印纸仓库", "亚龙彩激纸仓库", "亚龙打印纸仓库", "传真纸仓库", "其他复印纸仓库", "包装箱仓库", "国纸联图纸仓库", "国纸联打印纸库", "图纸仓库", "彩喷纸/高光相纸仓库", "旗舰办公耗材仓库", "晨鸣复印纸", "本册仓库", "次品仓库", "生活用纸仓库", "进口品复印纸仓库", "金胜浦复印纸仓库", "金胜浦打印纸仓库", "隐藏仓库"], "仓库编码": ["0101", "0103", "0104", "0105", "0106", "0201", "0202", "03", "0301", "0302", "0401", "05", "06", "07", "08", "0901", "0902", "50", "52", "53", "54", "1101"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:21.501422+08
4	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["刘见", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
224	40005	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:07:21.501422+08
125	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "孙许铭", "张昊昊", "张枭", "徐飞", "王加壮", "田银堂", "艾全", "苏月军", "范哲", "董富海", "齐腾飞"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品", "铜版纸"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
226	30003	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-13 09:08:12.826753+08
117	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
206	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-12 22:17:40.534996+08
207	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-12 22:17:40.534996+08
208	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-12 22:20:38.035467+08
185	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 14:49:10.427456+08
137	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "调拨", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:45.237579+08
43	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
168	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 10:12:57.258057+08
167	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 10:12:41.740473+08
196	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 20:28:56.400746+08
20	3	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["地区", "客户简称", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货分类": ["a度复印纸", "COPY&LASER复印纸", "IK PLUS(non PEEC)复印纸", "一品绿复印纸", "三星小钢炮复印纸", "三星旗舰复印纸", "二星旗舰复印纸", "五星旗舰复印纸", "亚太森博(B/K型)通用包", "优仕复印纸", "全通复印纸", "旗兵复印纸", "旗舰工程绘图纸", "未来世界打印纸", "炫彩高品乐复印纸", "爱仕复印纸", "特级红旗舰复印纸", "生活用品", "生活用纸", "百顺复印纸", "益纸赞复印纸", "经典小钢炮复印纸", "至冠复印纸", "至冠彩激纸", "销售折扣"], "存货顶级分类": ["亚太复印纸", "亚龙复印纸复印纸", "亚龙工程纸", "亚龙打印纸", "国纸联打印纸", "彩色复印纸", "折扣", "晨鸣复印纸", "生活用品", "生活用纸"]}, "inclusions": {"存货分类": ["(G)飞碟打印纸", "BMO复印纸", "Clearance IK ECO复印纸", "LAZER复印纸", "ZAP复印纸", "丽雅复印纸", "冲击波复印纸", "博雅复印纸", "善印复印纸", "复智复印纸", "多利复印纸", "天剑复印纸", "太空人复印纸", "如佳复印纸", "小钢炮彩色复印纸", "尖兵复印纸", "广利复印纸", "战神复印纸", "旗舰彩色复印纸", "星际战舰复印纸", "未来世界复印纸", "柏洋复印纸", "标兵复印纸", "清风复印纸", "碧云天复印纸", "祥云复印纸", "精品全通复印纸", "绿色城堡打印纸", "绿铭洋复印纸", "蓝旗舰复印纸", "蓝晨鸣复印纸", "金旗舰复印纸", "金晨鸣复印纸", "金铭洋复印纸", "雪莲复印纸", "青松复印纸", "鳄鱼微笑复印纸", "鳄鱼微笑打印纸", "黄金搭档复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货分类": ["(G)飞碟打印纸", "BMO复印纸", "Clearance IK ECO复印纸", "LAZER复印纸", "ZAP复印纸", "丽雅复印纸", "冲击波复印纸", "博雅复印纸", "善印复印纸", "复智复印纸", "多利复印纸", "天剑复印纸", "太空人复印纸", "如佳复印纸", "小钢炮彩色复印纸", "尖兵复印纸", "广利复印纸", "战神复印纸", "旗舰彩色复印纸", "星际战舰复印纸", "未来世界复印纸", "柏洋复印纸", "标兵复印纸", "清风复印纸", "碧云天复印纸", "祥云复印纸", "精品全通复印纸", "绿色城堡打印纸", "绿铭洋复印纸", "蓝旗舰复印纸", "蓝晨鸣复印纸", "金旗舰复印纸", "金晨鸣复印纸", "金铭洋复印纸", "雪莲复印纸", "青松复印纸", "鳄鱼微笑复印纸", "鳄鱼微笑打印纸", "黄金搭档复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
139	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-10 09:42:45.237579+08
41	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "调拨", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
237	30006	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": ["成本金额"], "menuLimit": 200, "exclusions": {"日期": ["2026-06-07T00:00:00"], "单据来源": ["库存", "期初", "采购订单"]}, "inclusions": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"日期": ["2026-05-01T00:00:00", "2026-05-06T00:00:00", "2026-05-07T00:00:00", "2026-05-08T00:00:00", "2026-05-09T00:00:00", "2026-05-11T00:00:00", "2026-05-12T00:00:00", "2026-05-13T00:00:00", "2026-05-14T00:00:00", "2026-05-15T00:00:00", "2026-05-16T00:00:00", "2026-05-18T00:00:00", "2026-05-19T00:00:00", "2026-05-20T00:00:00", "2026-05-21T00:00:00", "2026-05-22T00:00:00", "2026-05-23T00:00:00", "2026-05-25T00:00:00", "2026-05-26T00:00:00", "2026-05-27T00:00:00", "2026-05-28T00:00:00", "2026-05-29T00:00:00", "null"], "单据来源": ["发货单"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-30 09:51:14.211817+08
106	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
103	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
6	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
8	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
13	2	table	新格式1		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
10	2	table	上次查询		[]	\N	{"cols": ["月", "年"], "rows": ["客户简称", "存货分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货分类": ["APP晴空蓝复印纸", "三星旗舰复印纸", "小钢炮彩色复印纸", "生活类"]}, "inclusions": {"存货分类": ["二星旗舰复印纸", "未来世界复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货分类": ["二星旗舰复印纸", "未来世界复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
11	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "孙许铭", "张昊昊", "张枭", "徐飞", "王加壮", "田银堂", "艾全", "苏月军", "范哲", "董富海", "齐腾飞"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品", "铜版纸"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
123	2	table	上次查询		[]	\N	{"cols": ["月", "年"], "rows": ["联系人", "客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"月": ["10", "11", "12"], "存货顶级分类": ["亚龙工程纸", "亚龙打印纸", "国纸联打印纸", "彩色复印纸", "折扣", "晨鸣复印纸", "生活用纸", "金胜浦复印纸"]}, "inclusions": {"月": ["1", "2", "3", "4", "5", "6", "7", "8", "9"], "存货顶级分类": ["亚太复印纸", "亚龙复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"月": ["1", "2", "3", "4", "5", "6", "7", "8", "9"], "存货顶级分类": ["亚太复印纸", "亚龙复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
129	2	table	上次查询		[]	\N	{"cols": [], "rows": ["仓库"], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
112	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
5	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
113	2	table	新格式1		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
107	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
120	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
110	2	table	上次查询		[]	\N	{"cols": ["月", "年"], "rows": ["客户简称", "存货分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货分类": ["APP晴空蓝复印纸", "三星旗舰复印纸", "小钢炮彩色复印纸", "生活类"]}, "inclusions": {"存货分类": ["二星旗舰复印纸", "未来世界复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货分类": ["二星旗舰复印纸", "未来世界复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
9	2	table	上次查询		[]	\N	{"cols": ["月", "年"], "rows": ["联系人", "客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"月": ["10", "11", "12"], "存货顶级分类": ["亚龙工程纸", "亚龙打印纸", "国纸联打印纸", "彩色复印纸", "折扣", "晨鸣复印纸", "生活用纸", "金胜浦复印纸"]}, "inclusions": {"月": ["1", "2", "3", "4", "5", "6", "7", "8", "9"], "存货顶级分类": ["亚太复印纸", "亚龙复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"月": ["1", "2", "3", "4", "5", "6", "7", "8", "9"], "存货顶级分类": ["亚太复印纸", "亚龙复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
114	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "李健", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚太复印纸", "亚龙传真纸类", "亚龙包装箱包装箱", "亚龙复印纸", "亚龙工程纸", "亚龙打印纸", "双胶纸", "国纸联打印纸", "弃用产品", "彩色复印纸", "折扣", "收银纸类", "生活用品", "生活用纸", "金盛打印纸", "金胜浦复印纸"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
109	2	table	上次查询		[]	\N	{"cols": ["月", "年"], "rows": ["联系人", "客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"月": ["10", "11", "12"], "存货顶级分类": ["亚龙工程纸", "亚龙打印纸", "国纸联打印纸", "彩色复印纸", "折扣", "晨鸣复印纸", "生活用纸", "金胜浦复印纸"]}, "inclusions": {"月": ["1", "2", "3", "4", "5", "6", "7", "8", "9"], "存货顶级分类": ["亚太复印纸", "亚龙复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"月": ["1", "2", "3", "4", "5", "6", "7", "8", "9"], "存货顶级分类": ["亚太复印纸", "亚龙复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
127	2	table	新格式1		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
104	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["刘见", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:04:11.59856+08
128	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "李健", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚太复印纸", "亚龙传真纸类", "亚龙包装箱包装箱", "亚龙复印纸", "亚龙工程纸", "亚龙打印纸", "双胶纸", "国纸联打印纸", "弃用产品", "彩色复印纸", "折扣", "收银纸类", "生活用品", "生活用纸", "金盛打印纸", "金胜浦复印纸"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
116	2	table	仓库发货量		[]	\N	{"cols": ["年", "月"], "rows": ["仓库", "存货分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"仓库": ["null", "传真纸仓库", "次品仓库"]}, "inclusions": {"仓库": ["亚龙图纸仓库", "亚龙复印纸仓库", "亚龙打印纸仓库", "国纸联复印纸库", "国纸联打印纸库", "旗舰办公耗材仓库", "生活用纸仓库"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库": ["亚龙图纸仓库", "亚龙复印纸仓库", "亚龙打印纸仓库", "国纸联复印纸库", "国纸联打印纸库", "旗舰办公耗材仓库", "生活用纸仓库"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
126	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 17:05:44.20326+08
12	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
3	2	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货顶级分类", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"客户经理": ["公司", "刘见", "徐飞", "苏月军", "范哲", "董富海"], "存货顶级分类": ["亚龙传真纸类", "亚龙图纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "国纸联打印纸", "折扣", "旗舰办公耗材类", "生活用品类", "金胜浦产品"]}, "inclusions": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"客户经理": ["李隆勋"], "存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
2	2	table	仓库发货量		[]	\N	{"cols": ["年", "月"], "rows": ["仓库", "存货分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"仓库": ["null", "传真纸仓库", "次品仓库"]}, "inclusions": {"仓库": ["亚龙图纸仓库", "亚龙复印纸仓库", "亚龙打印纸仓库", "国纸联复印纸库", "国纸联打印纸库", "旗舰办公耗材仓库", "生活用纸仓库"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"仓库": ["亚龙图纸仓库", "亚龙复印纸仓库", "亚龙打印纸仓库", "国纸联复印纸库", "国纸联打印纸库", "旗舰办公耗材仓库", "生活用纸仓库"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
214	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:05:46.642336+08
18	3	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["存货分类", "客户简称", "存货顶级分类"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙彩喷/高光相纸类", "亚龙打印纸类", "亚龙本册类", "国纸联复印纸", "彩激纸", "折扣", "旗舰办公耗材类", "生活用品类"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类", "晨鸣复印纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
63	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:18:33.84674+08
64	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:18:33.84674+08
21	3	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2012", "2013", "2014", "2015"], "月": ["1", "2", "3", "4", "5"], "地区": ["东营市", "临沂市", "北京市", "威海市", "宁波市", "山西省", "徐州市", "德州市", "日照市", "枣庄市", "沧州市", "泰安市", "济宁市", "淄博市", "滨州市", "烟台市", "聊城市", "莱芜市", "菏泽市", "西安市", "郑州市", "鄂尔多斯市", "青岛市"], "存货分类编码": ["0100", "0101", "0102", "0103", "0104", "0106", "0121", "0122", "0124", "0125", "0139", "0140", "0141", "0142", "0143", "0144", "0145", "0146", "0147", "0148", "0160", "0161", "0162", "0163", "0164", "0165", "0166", "0167", "0168", "0169", "0170", "0171", "0172", "0173", "0174", "0175", "0176", "0177", "0201", "0202", "0203", "0204", "0205", "0206", "0207", "0208", "0211", "0212", "0213", "0214", "0216", "0217", "0218", "0219", "0220", "0221", "0222", "0223", "0224", "0225", "0301", "0302", "0303", "0401", "0404", "0501", "0603", "0604", "0700", "0701", "0702", "0703", "0704", "0705", "0708", "0709", "0711", "0714", "0802", "0901", "41", "1001", "1102", "1104", "1107", "1111", "1112", "1113", "1114", "1141", "1183", "1211", "1212", "1221", "1222", "1643", "1644", "1645", "1646", "1647", "1648", "1649", "1652", "1653", "1660", "1661", "1662", "1663", "1664", "2209", "2302", "5101", "5102", "5103", "9801", "9802", "9803", "9806", "9807", "9809", "9810", "9811", "9812", "9820", "9823", "9851"]}, "inclusions": {"年": ["2016"], "月": ["6", "7", "8", "9", "10", "11", "12"], "地区": ["潍坊市"], "存货分类编码": ["0002"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"年": ["2016"], "月": ["6", "7", "8", "9", "10", "11", "12"], "地区": ["潍坊市"], "存货分类编码": ["0002"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
56	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:15:07.955009+08
209	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-12 22:20:38.035467+08
22	3	table	上次查询		[]	\N	{"cols": ["月"], "rows": ["客户简称", "存货名称"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货名称": ["(G)飞碟复印纸", "三星红包装箱", "三星红旗舰复印纸", "三星蓝旗舰复印纸", "乐透复印纸(昆)", "互利复印纸(昆)", "冲击波复印纸", "博雅复印纸", "善印复印纸", "回音谷复印纸", "太空人复印纸", "太空人打印纸", "太空人特规纸", "如佳复印纸", "小钢炮T恤", "小钢炮传真纸", "小钢炮彩印复印纸", "小钢炮彩色复印纸", "小钢炮收银纸", "尖兵复印纸(昆)", "幻象复印纸", "广利复印纸(昆)", "战神复印纸", "指向复印纸", "文悦复印纸", "新清新百合盒抽", "旗兵复印纸(昆)", "旗舰包装箱", "旗舰复印纸", "旗舰天然描图纸", "旗舰工程复印纸", "旗舰工程绘图纸", "旗舰彩激纸", "旗舰彩色复印纸", "旗舰打印纸", "旗舰打印纸内塑料袋", "旗舰特规纸", "标兵复印纸(昆)", "清风复印纸", "特级红旗舰复印纸", "碧云天复印纸", "神盾复印纸", "祥云复印纸", "精兵复印纸(昆)", "红旗舰包装箱", "红旗舰打印纸", "红旗舰打印纸内塑料袋", "红旗舰特规纸", "纯净复印纸", "经济小钢炮复印纸", "绿晨鸣复印纸", "绿色城堡复印纸", "绿铭洋复印纸", "胡姬花花生油", "蓝旗舰彩色复印纸", "蓝旗舰打印纸", "速利复印纸(昆)", "金旗舰彩喷纸", "金晨鸣复印纸", "金荷复印纸", "金铭洋复印纸", "销售折扣(QT)", "销售折扣(ZP)", "高峰复印纸(昆)", "鳄鱼微笑复印纸", "鳄鱼微笑打印纸", "鳄鱼微笑特规纸", "黄金搭档打印纸", "黄金搭档特规纸", "（新）小钢炮彩色复印纸"]}, "inclusions": {"存货名称": ["绿色城堡打印纸", "绿色城堡特规纸"]}, "rendererName": "表格", "aggregatorName": "求和", "inclusionsInfo": {"存货名称": ["绿色城堡打印纸", "绿色城堡特规纸"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
210	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:03:05.107724+08
66	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:30:19.752979+08
211	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:03:05.107724+08
228	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:09:48.782771+08
229	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:13:26.690251+08
230	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:13:26.690251+08
16	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
57	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:16:08.762179+08
17	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
55	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:15:07.955009+08
59	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:16:22.60677+08
62	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:17:51.032185+08
58	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:16:08.762179+08
23	3	table	上次查询		[]	\N	{"cols": [], "rows": [], "vals": [], "menuLimit": 200, "exclusions": {}, "inclusions": {}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-05 18:01:12.77891+08
60	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 13:16:22.60677+08
65	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-09 16:30:19.752979+08
184	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-11 14:49:10.427456+08
227	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-13 09:09:48.782771+08
233	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-25 12:55:40.201189+08
234	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	t	2026-06-25 12:55:40.201189+08
235	3	table	新格式		[]	\N	{"cols": [], "rows": ["客户经理", "地区"], "vals": [], "menuLimit": 200, "exclusions": {"年": ["2016"], "存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "频数", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-27 11:25:37.858224+08
236	3	table	上次查询		[]	\N	{"cols": [], "rows": ["客户经理", "地区", "数量"], "vals": ["数量"], "menuLimit": 200, "exclusions": {"存货顶级分类": ["亚龙传真纸类", "亚龙包装箱", "亚龙图纸类", "亚龙打印纸类", "国纸联复印纸", "折扣", "收银纸", "旗舰办公耗材类", "晨鸣复印纸", "滞销品", "生活用品类", "金华盛打印纸"]}, "inclusions": {"存货顶级分类": ["亚龙复印纸类"]}, "rendererName": "表格", "aggregatorName": "列出非重复值", "inclusionsInfo": {"存货顶级分类": ["亚龙复印纸类"]}, "hiddenAttributes": [], "derivedAttributes": {}, "autoSortUnusedAttrs": false, "unusedAttrsVertical": 85}	0	f	2026-06-27 11:25:37.858224+08
\.


--
-- Data for Name: erp_rpt_execution_log; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_execution_log (id, report_id, user_id, params, row_count, duration_ms, is_success, error_message, executed_at) FROM stdin;
\.


--
-- Data for Name: erp_rpt_field; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_field (id, report_id, field_name, field_title, field_type, sort_order, width, align, is_display, is_sortable, is_filterable, is_groupable, is_summary, summary_type, format_pattern, is_deleted, created_at) FROM stdin;
57	20002	年月	年月	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
58	20002	cwhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
59	20002	cInvCName	存货分类	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
60	20002	cInvStd	存货型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
511	3	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
512	3	仓库	仓库	string	8	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
513	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
1226	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1227	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1228	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1229	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1230	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
38	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
61	20002	iquantity	数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1382	20002	年月	年月	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 21:23:10.117584+08
1383	20002	cwhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 21:23:10.117584+08
1384	20002	cInvCName	存货分类	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 21:23:10.117584+08
1385	20002	cInvStd	存货型号	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 21:23:10.117584+08
768	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
769	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
770	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
771	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
772	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
773	30006	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
1015	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1031	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1032	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1033	30006	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1034	30006	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1017	30006	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1375	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1376	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1377	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1378	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1379	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1380	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
892	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
893	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
1272	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1273	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1386	20002	iquantity	数量	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 21:23:10.117584+08
1274	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1275	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1276	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
252	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
253	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
254	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
255	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
256	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
257	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
258	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
272	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
273	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
274	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
275	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
1277	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1278	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
879	40004	cAddress	地址	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
136	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
137	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
138	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
105	30004	客户编码	客户编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
106	30004	客户名称	客户名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
107	30004	期初	期初	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
108	30004	借方	借方	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
109	30004	贷方	贷方	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
110	30004	余额	余额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
79	30003	iYear	年	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
139	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
140	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
141	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
741	2	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
1788	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
142	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
880	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
881	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
882	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
1279	40004	cAddress	地址	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1280	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1018	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1019	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1020	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1021	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1022	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1281	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1282	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1284	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1285	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
80	30003	iMonth	月	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
81	30003	iDay	日	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
82	30003	cPzNum	凭证	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
83	30003	cDwCode	客户编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
84	30003	cDwName	客户名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
85	30003	dgst	摘要	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1023	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1286	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1287	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1288	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1289	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
86	30003	cOrderNo	订单号	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
111	30005	科目编码	科目编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
112	30005	科目名称	科目名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
113	30005	期初借	期初借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
114	30005	期初贷	期初贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
115	30005	本期借	本期借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
116	30005	本期贷	本期贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
117	30005	期末借	期末借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
118	30005	期末贷	期末贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
39	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
40	3	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
41	3	仓库	仓库	string	8	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1421	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
475	3	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
476	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
477	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
529	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
530	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
531	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
536	3	cus.iid		string	902	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
478	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
537	3	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
538	3	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
539	3	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
544	3	仓库	仓库	string	8	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
146	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
147	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
148	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
149	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
150	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
151	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
545	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
546	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
547	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
548	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
549	3	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
550	3	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
488	3	cus.iid		string	902	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
491	3	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
492	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
495	3	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
496	3	仓库	仓库	string	8	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
730	2	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
731	2	仓库	仓库	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
1722	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1723	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1724	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 10:57:42.29935+08
152	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
153	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
154	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
155	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
156	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1283	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
883	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
861	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
862	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
863	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
864	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
865	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
1294	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1295	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1296	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1297	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1298	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1255	30006	序号	序号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
497	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
1299	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
269	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
270	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
271	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
199	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
200	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
201	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
202	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
203	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
204	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
205	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
206	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
207	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
208	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
233	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
234	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
235	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
236	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
498	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
1290	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1291	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
499	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
500	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
501	3	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
502	3	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
357	1	ddate	单据日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
358	1	ccusname	客户	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
1292	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1293	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:11.425024+08
1369	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1370	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1371	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1372	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
503	3	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
505	3	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
566	3	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
359	1	cwhname	仓库	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
360	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
1373	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1300	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1301	40004	cAddress	地址	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1302	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1303	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1304	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1305	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1306	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1307	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1316	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1317	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1318	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1725	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 10:57:42.29935+08
1726	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1727	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1729	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 10:57:42.29935+08
1730	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 10:57:42.29935+08
1319	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1320	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
181	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1321	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
182	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
183	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
184	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
185	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
186	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
187	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
188	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
189	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1322	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1323	40004	cAddress	地址	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
158	40005	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
159	40005	cWhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
160	40005	cInvCode	存货编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
161	40005	cInvName	存货名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
162	40005	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
163	40005	cInvStd	型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
164	40005	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
567	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
568	3	cus.iid		string	902	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
504	3	cus.iid		string	902	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
47	3	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
48	3	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
49	3	cus.iid		string	902	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1324	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1325	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1326	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1327	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1328	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1329	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1330	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1341	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
229	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
1342	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1343	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1344	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1345	40004	cAddress	地址	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1346	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1347	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1348	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
473	3	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
474	3	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
532	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
533	3	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
534	3	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
535	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
551	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
493	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
1360	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1361	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1362	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1363	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1364	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1365	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1366	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1367	40004	cAddress	地址	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1368	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1568	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1569	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1570	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1571	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1572	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1573	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1574	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1575	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1576	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1577	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1578	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1579	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1580	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1581	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1582	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1583	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1584	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1585	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1586	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1587	40004	cAddress	地址	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1588	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
1589	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:08.552179+08
966	10002	数量	数量	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:17.54571+08
967	10002	成本单价	成本单价	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:17.54571+08
968	10002	成本	成本	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:17.54571+08
975	10002	成本	成本	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:32.808076+08
1050	10002	日期	发货日期	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 17:27:51.230203+08
1051	10002	发货单号	发货单号	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 17:27:51.230203+08
1052	10002	仓库	仓库	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 17:27:51.230203+08
1053	10002	存货名称	存货名称	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 17:27:51.230203+08
1054	10002	数量	数量	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 17:27:51.230203+08
1055	10002	成本单价	成本单价	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 17:27:51.230203+08
494	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
557	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
558	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
1256	30006	日期	日期	string	2	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1056	10002	成本	成本	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 17:27:51.230203+08
1590	10002	日期	发货日期	string	1	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:15.306969+08
559	3	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
560	3	仓库	仓库	string	8	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
561	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
562	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
563	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
564	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
565	3	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
1215	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
34	3	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
35	3	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1257	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1258	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1591	10002	发货单号	发货单号	string	2	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:15.306969+08
1592	10002	仓库	仓库	string	3	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:15.306969+08
1593	10002	存货名称	存货名称	string	4	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:15.306969+08
1594	10002	数量	数量	string	5	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:15.306969+08
1595	10002	成本单价	成本单价	string	6	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:15.306969+08
1596	10002	成本	成本	string	7	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:15.306969+08
36	3	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
514	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
515	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
516	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
517	3	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
518	3	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
519	3	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
699	2	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
1	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1259	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1260	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1261	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1262	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
239	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
240	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
241	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
242	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
243	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
285	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
286	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
1473	2	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1474	2	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1797	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1798	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1799	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1800	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1801	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1802	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1475	2	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
287	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
288	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
289	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
297	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
180	40005	计算成本	计算成本	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
781	40005	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
782	40005	cWhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
520	3	cus.iid		string	902	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
553	3	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
554	3	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
555	3	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
556	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:30:19.752979+08
37	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
543	3	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
1216	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1217	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1218	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1219	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1220	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1221	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1222	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1223	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1224	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
1225	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 14:49:10.427456+08
783	40005	cInvCode	存货编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
784	40005	cInvName	存货名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
785	40005	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
786	40005	cInvStd	型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
1597	40005	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1598	40005	cWhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1420	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1599	40005	cInvCode	存货编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1600	40005	cInvName	存货名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1601	40005	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1602	40005	cInvStd	型号	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1603	40005	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1604	40005	cAddress	地址	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1605	40005	cComUnitName	单位	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1606	40005	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1607	40005	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1608	40005	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1609	40005	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
197	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
198	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
264	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
291	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
292	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
293	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
294	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
295	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
296	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
994	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
995	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
1610	40005	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1611	40005	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
969	10002	日期	发货日期	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:32.808076+08
970	10002	发货单号	发货单号	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:32.808076+08
971	10002	仓库	仓库	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:32.808076+08
996	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
997	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
998	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
999	30006	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1000	30006	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1263	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1264	30006	数量	数量	string	10	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1265	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1423	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1424	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1425	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1426	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1427	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1428	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1429	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1430	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1481	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
972	10002	存货名称	存货名称	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:32.808076+08
973	10002	数量	数量	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:32.808076+08
1612	40005	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1613	40005	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1614	40005	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1615	40005	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1616	40005	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1617	40005	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1618	40005	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1482	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
209	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
210	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
211	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
212	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
213	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
214	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
215	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
216	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
1619	40005	计算成本	计算成本	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:07:21.501422+08
1483	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1484	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1485	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1486	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1487	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1488	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1489	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1490	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1491	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
540	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
1308	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
437	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-08 16:40:40.842467+08
1504	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1505	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1506	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1507	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1309	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1310	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1311	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1312	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1313	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1314	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1315	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:31:54.04585+08
1374	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
165	40005	cAddress	地址	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
166	40005	cComUnitName	单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
167	40005	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
168	40005	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1476	2	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1709	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 10:57:02.658047+08
1710	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 10:57:02.658047+08
1437	2	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1734	2	dcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1440	2	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1441	2	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1463	2	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1464	2	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1438	2	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1439	2	仓库	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1469	2	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1470	2	仓库	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1735	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1736	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
541	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
542	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
169	40005	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
170	40005	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
171	40005	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
172	40005	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
173	40005	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1508	40007	iquantity	数量	string	11	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1492	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1509	40007	iSum	金额	string	12	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
174	40005	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
175	40005	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
176	40005	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
177	40005	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
178	40005	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
179	40005	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1620	30004	客户编码	客户编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:04.412237+08
1621	30004	客户名称	客户名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:04.412237+08
1622	30004	期初	期初	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:04.412237+08
1623	30004	借方	借方	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:04.412237+08
1624	30004	贷方	贷方	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:04.412237+08
1625	30004	余额	余额	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:04.412237+08
905	30005	期初贷	期初贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
906	30005	本期借	本期借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
907	30005	本期贷	本期贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
908	30005	期末借	期末借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
909	30005	期末贷	期末贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
1652	30005	科目编码	科目编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
1653	30005	科目名称	科目名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
1654	30005	期初借	期初借	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
1655	30005	期初贷	期初贷	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
1656	30005	本期借	本期借	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
1657	30005	本期贷	本期贷	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
1658	30005	期末借	期末借	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
1659	30005	期末贷	期末贷	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:19.973521+08
787	40005	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
230	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
231	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
232	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
192	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
193	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
194	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
195	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
196	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 10:59:15.353205+08
284	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
298	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
299	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
300	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
301	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
302	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
303	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
290	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 11:56:16.808705+08
244	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
245	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
265	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
266	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
267	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
268	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
279	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
788	40005	cAddress	地址	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
789	40005	cComUnitName	单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
790	40005	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
791	40005	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
792	40005	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
793	40005	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
794	40005	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
795	40005	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
796	40005	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
797	40005	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
798	40005	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
799	40005	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
800	40005	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
801	40005	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
802	40005	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
803	40005	计算成本	计算成本	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:43:56.388044+08
804	40005	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
805	40005	cWhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
806	40005	cInvCode	存货编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
807	40005	cInvName	存货名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
237	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
808	40005	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
809	40005	cInvStd	型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
87	30003	cDLCode	发货单	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
88	30003	cSaleOut	出库单	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
89	30003	vtype	单据类型	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
90	30003	vid	单据号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
91	30003	exchname	币种	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
92	30003	jf_s	应收数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
93	30003	jf_f	应收原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
94	30003	jf	应收本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
910	30003	iYear	年	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
911	30003	iMonth	月	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
912	30003	iDay	日	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
913	30003	cPzNum	凭证	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
914	30003	cDwCode	客户编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
915	30003	cDwName	客户名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
916	30003	dgst	摘要	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
917	30003	cOrderNo	订单号	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
918	30003	cDLCode	发货单	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
919	30003	cSaleOut	出库单	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
920	30003	vtype	单据类型	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
921	30003	vid	单据号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
922	30003	exchname	币种	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
923	30003	jf_s	应收数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
924	30003	jf_f	应收原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
925	30003	jf	应收本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
238	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:06:52.231462+08
280	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
190	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
191	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
220	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
221	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
246	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
247	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
248	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
249	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
250	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
143	40004	cAddress	地址	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
144	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
251	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 09:07:11.037639+08
259	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
260	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
261	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
262	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
263	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:19:33.906944+08
222	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
223	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
224	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
225	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
1422	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1493	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1494	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1495	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1496	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-13 09:03:05.107724+08
1529	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1530	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1531	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
226	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
227	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
228	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:35:56.286467+08
281	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
282	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
283	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
304	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
1266	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1759	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1760	2	cInvTopCls	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1532	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
305	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
306	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
145	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
810	40005	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
811	40005	cAddress	地址	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
812	40005	cComUnitName	单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
813	40005	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
814	40005	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
815	40005	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
816	40005	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
817	40005	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
818	40005	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
819	40005	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
820	40005	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
821	40005	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
926	30003	df_s	收回数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
927	30003	df_f	收回原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
928	30003	df	收回本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
929	30003	ye_s	余额数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
930	30003	ye_f	余额原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
931	30003	ye	余额本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
932	30003	dExpireDate	到期日	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
933	30003	cDefine9	结算方式	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
884	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
885	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
886	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
887	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
888	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
889	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
890	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
891	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
1533	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1534	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
742	20002	年月	年月	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:06.852037+08
743	20002	cwhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:06.852037+08
744	20002	cInvCName	存货分类	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:06.852037+08
745	20002	cInvStd	存货型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:06.852037+08
746	20002	iquantity	数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:06.852037+08
822	40005	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
823	40005	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
824	40005	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
825	40005	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
826	40005	计算成本	计算成本	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:04.235179+08
827	40005	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
828	40005	cWhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
829	40005	cInvCode	存货编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
830	40005	cInvName	存货名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
831	40005	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
934	30003	cDefine16	发票金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
307	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
308	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
464	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
465	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
466	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
467	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
468	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
469	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
470	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
471	40007	iquantity	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
472	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
217	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
218	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
375	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
376	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
377	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
378	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
379	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
380	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
381	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
382	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
383	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
460	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
461	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
462	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
463	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 08:37:52.702686+08
219	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-06 11:24:24.281518+08
1403	40007	ddate	日期	string	0	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1404	40007	csocode	订单号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1405	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1406	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1407	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1408	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1409	40007	cdcname	地区	string	6	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1410	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1411	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1412	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
935	30003	cCusDefine10	签约品牌	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:08.889715+08
936	30003	iYear	年	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
937	30003	iMonth	月	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
938	30003	iDay	日	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
939	30003	cPzNum	凭证	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
940	30003	cDwCode	客户编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
941	30003	cDwName	客户名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
942	30003	dgst	摘要	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
943	30003	cOrderNo	订单号	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
944	30003	cDLCode	发货单	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
945	30003	cSaleOut	出库单	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
946	30003	vtype	单据类型	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
947	30003	vid	单据号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
948	30003	exchname	币种	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
949	30003	jf_s	应收数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
157	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
866	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
867	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
868	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
869	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
870	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
871	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
872	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
873	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
874	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
875	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
876	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
832	40005	cInvStd	型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
833	40005	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
834	40005	cAddress	地址	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
835	40005	cComUnitName	单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
836	40005	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
837	40005	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
838	40005	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
877	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
1413	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
878	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:58.893501+08
839	40005	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
840	40005	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
841	40005	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
842	40005	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
843	40005	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
844	40005	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
845	40005	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
846	40005	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
847	40005	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
848	40005	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
849	40005	计算成本	计算成本	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:45:20.37691+08
950	30003	jf_f	应收原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
951	30003	jf	应收本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
952	30003	df_s	收回数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
953	30003	df_f	收回原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
954	30003	df	收回本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
955	30003	ye_s	余额数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
956	30003	ye_f	余额原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
957	30003	ye	余额本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
958	30003	dExpireDate	到期日	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
959	30003	cDefine9	结算方式	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
960	30003	cDefine16	发票金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
961	30003	cCusDefine10	签约品牌	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:49:20.225169+08
1626	30003	iYear	年	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1627	30003	iMonth	月	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1628	30003	iDay	日	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1629	30003	cPzNum	凭证	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1630	30003	cDwCode	客户编码	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1631	30003	cDwName	客户名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1414	40007	iquantity	数量	string	11	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1415	40007	iSum	金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-12 22:19:42.211335+08
1450	40007	ddate	日期	string	0	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1451	40007	csocode	订单号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1452	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1453	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1454	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1455	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1456	40007	cdcname	地区	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1457	40007	cinvcode	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1458	40007	cinvname	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1459	40007	cinvstd	型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1460	40007	iTaxUnitPrice	单价	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1461	40007	iquantity	数量	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1462	40007	iSum	金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 08:53:31.481622+08
1497	40007	ddate	日期	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1498	40007	csocode	订单号	string	1	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1499	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1500	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1501	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1502	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
1503	40007	cdcname	地区	string	6	120	left	t	t	f	f	f		\N	f	2026-06-13 09:05:27.163472+08
974	10002	成本单价	成本单价	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:32.808076+08
1231	10002	日期	发货日期	string	1	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:09.463658+08
1232	10002	发货单号	发货单号	string	2	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:09.463658+08
1233	10002	仓库	仓库	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:09.463658+08
1234	10002	存货名称	存货名称	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:09.463658+08
1235	10002	数量	数量	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:09.463658+08
1236	10002	成本单价	成本单价	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:09.463658+08
1237	10002	成本	成本	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:09.463658+08
1632	30003	dgst	摘要	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1633	30003	cOrderNo	订单号	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1634	30003	cDLCode	发货单	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1535	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1536	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1537	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1538	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1539	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1540	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1471	2	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1331	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1332	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1333	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1334	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1335	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1635	30003	cSaleOut	出库单	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1636	30003	vtype	单据类型	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1637	30003	vid	单据号	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1638	30003	exchname	币种	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1639	30003	jf_s	应收数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1640	30003	jf_f	应收原币	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1336	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
1337	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:46:50.618099+08
850	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
851	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
852	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
1641	30003	jf	应收本币	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
853	40004	cInvName	存货名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
854	40004	cInvAbbCode	附加码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
855	40004	cInvStd	型号	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
856	40004	cInvCCode	分类编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
857	40004	cAddress	地址	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
858	40004	cComUnitName	单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
859	40004	cAssUnit	辅助单位	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
860	40004	QCJCSL	期初数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-10 09:46:35.966377+08
1338	40004	cWhCode	仓库编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1472	2	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1557	2	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1558	2	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1559	2	发货地址	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1339	40004	cWhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1340	40004	cInvCode	存货编码	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1642	30003	df_s	收回数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1643	30003	df_f	收回原币	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1644	30003	df	收回本币	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1645	30003	ye_s	余额数量	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1541	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1267	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1268	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1269	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1270	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
1271	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:56.400746+08
2106	30006	序号	序号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
95	30003	df_s	收回数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
96	30003	df_f	收回原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
97	30003	df	收回本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
98	30003	ye_s	余额数量	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
99	30003	ye_f	余额原币	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
100	30003	ye	余额本币	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
101	30003	dExpireDate	到期日	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
102	30003	cDefine9	结算方式	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
103	30003	cDefine16	发票金额	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
104	30003	cCusDefine10	签约品牌	string	0	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1542	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1543	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1544	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-13 09:05:46.642336+08
1660	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1661	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1662	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1663	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1664	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1665	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1666	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1667	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1668	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1676	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1677	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1678	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1679	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1680	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1681	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1682	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1683	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1684	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1685	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1686	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1687	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1688	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1689	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1690	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
1691	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-13 09:13:26.690251+08
552	3	cus.iid		string	902	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:18:33.84674+08
1669	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1670	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1671	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1672	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
894	30005	科目编码	科目编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
895	30005	科目名称	科目名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
896	30005	期初借	期初借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
897	30005	期初贷	期初贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
898	30005	本期借	本期借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
899	30005	本期贷	本期贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
900	30005	期末借	期末借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
1731	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1560	2	单据日期	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1561	2	件数	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1562	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1732	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1733	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1815	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1816	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1817	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1818	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
901	30005	期末贷	期末贷	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:14.657889+08
902	30005	科目编码	科目编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
903	30005	科目名称	科目名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
1673	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
1674	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
904	30005	期初借	期初借	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:48:18.185372+08
1675	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-13 09:09:48.782771+08
42	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1952	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1953	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1954	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1955	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1956	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1957	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1958	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1959	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1960	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1961	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1962	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1963	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1964	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1965	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1966	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
1967	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-25 12:55:40.201189+08
2073	3	年	年	string	1	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2074	3	月	月	string	2	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2075	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2076	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2077	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2078	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2079	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2080	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2081	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2082	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2083	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2084	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2085	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2086	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2087	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
2088	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	f	2026-06-27 11:25:37.858224+08
582	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
680	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
681	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
682	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
683	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
684	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
421	1	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
1749	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 10:57:57.117666+08
1750	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 10:57:57.117666+08
1751	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1752	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1753	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1754	2	dcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1775	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1776	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1777	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
724	2	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
31	2	单据日期	单据日期	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
32	2	件数	件数	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
33	2	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
688	2	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
705	2	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
690	2	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
691	2	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
604	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
1349	40004	QCJCJS	期初件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1350	40004	QCJCJE	期初金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1351	40004	BQRKSL	入库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1352	40004	BQRKJS	入库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1353	40004	BQRKJE	入库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1354	40004	BQCKSL	出库数量	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1355	40004	BQCKJS	出库件数	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1356	40004	BQCKJE	出库金额	string	0	120	left	f	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1357	40004	QMJCSL	期末数量	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1358	40004	QMJCJS	期末件数	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
1359	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:48:25.355091+08
976	30004	客户编码	客户编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:58.094505+08
977	30004	客户名称	客户名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:58.094505+08
978	30004	期初	期初	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:58.094505+08
979	30004	借方	借方	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:58.094505+08
980	30004	贷方	贷方	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:58.094505+08
981	30004	余额	余额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:58.094505+08
1057	30004	客户编码	客户编码	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-11 11:41:36.781744+08
1058	30004	客户名称	客户名称	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-11 11:41:36.781744+08
1059	30004	期初	期初	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-11 11:41:36.781744+08
1060	30004	借方	借方	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-11 11:41:36.781744+08
1061	30004	贷方	贷方	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-11 11:41:36.781744+08
1062	30004	余额	余额	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-11 11:41:36.781744+08
1646	30003	ye_f	余额原币	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1647	30003	ye	余额本币	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1648	30003	dExpireDate	到期日	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
605	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
1036	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
2107	30006	日期	日期	string	2	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2108	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2109	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2110	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2111	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2112	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2113	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2114	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2115	30006	数量	数量	string	10	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2116	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2117	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2118	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2119	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
50	10002	日期	发货日期	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
51	10002	发货单号	发货单号	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
52	10002	仓库	仓库	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
53	10002	存货名称	存货名称	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
54	10002	数量	数量	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
55	10002	成本单价	成本单价	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
56	10002	成本	成本	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
962	10002	日期	发货日期	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:17.54571+08
963	10002	发货单号	发货单号	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:17.54571+08
964	10002	仓库	仓库	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:17.54571+08
965	10002	存货名称	存货名称	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:50:17.54571+08
1649	30003	cDefine9	结算方式	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1650	30003	cDefine16	发票金额	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
1651	30003	cCusDefine10	签约品牌	string	0	120	left	f	t	f	f	f		\N	f	2026-06-13 09:08:12.826753+08
606	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
607	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
608	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
609	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
610	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
611	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
685	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
622	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
623	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
624	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
625	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
626	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
627	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
612	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
2120	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
644	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
645	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
646	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
647	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
385	1	ddate	单据日期	date	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
648	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
649	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
650	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
651	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
652	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
653	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
654	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
655	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
656	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
657	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
658	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
659	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
660	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
613	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
614	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
615	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
616	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
617	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
618	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
619	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
620	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
671	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
672	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
1766	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
386	1	ccusname	客户	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
387	1	cwhname	仓库	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
388	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
389	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
390	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
361	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
362	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
363	1	iquantity	数量	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
364	1	iTaxUnitPrice	单价	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
365	1	iSum	金额	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
366	1	ccusAbbName	客户简称	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
367	1	ccusPerson	联系人	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
368	1	cshipAddress	送货地址	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
369	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
370	1	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
384	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
403	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
2	1	ddate	单据日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
3	1	ccusname	客户	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
412	1	iSum	金额	string	10	90	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
413	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
414	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
4	1	cwhname	仓库	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
5	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
6	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
7	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
2121	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
2122	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:14.211817+08
989	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
990	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
991	30006	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
992	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
993	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
119	30006	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
120	30006	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
121	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
122	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
123	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
124	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1008	30006	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
774	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
775	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
8	1	iquantity	数量	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
424	1	ccusname	客户	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
425	1	cwhname	仓库	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
426	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
427	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
428	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
429	1	iquantity	数量	string	8	60	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
430	1	iTaxUnitPrice	单价	string	9	80	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
431	1	iSum	金额	string	10	90	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
432	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
433	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
434	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
435	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
436	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-08 16:40:40.842467+08
445	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
446	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
447	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
448	1	iquantity	数量	string	8	60	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
449	1	iTaxUnitPrice	单价	string	9	80	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
450	1	iSum	金额	string	10	90	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
451	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
452	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
453	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
1100	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
393	1	iSum	金额	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
438	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-08 16:40:40.842467+08
439	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-08 16:40:40.842467+08
440	1	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
1083	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1139	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	count	\N	t	2026-06-11 14:02:21.270832+08
13	1	cshipAddress	送货地址	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
15	1	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
415	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
416	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
417	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-08 16:40:19.35884+08
418	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-08 16:40:19.35884+08
419	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-08 16:40:19.35884+08
420	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-08 16:40:19.35884+08
1145	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1146	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:02:21.270832+08
1147	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1148	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:02:21.270832+08
1149	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
673	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
674	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
675	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
676	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
677	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
678	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
679	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
686	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
687	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:01:24.192871+08
621	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
637	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
638	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
639	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
640	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
641	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
642	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
643	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:15.903893+08
661	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
662	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
663	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
664	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
1150	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1151	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1152	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1153	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 14:02:21.270832+08
1154	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 14:02:21.270832+08
353	1	cshipAddress	送货地址	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
354	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
355	1	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
356	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:52:11.91517+08
422	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
423	1	ddate	单据日期	date	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:40.842467+08
14	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
341	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
350	1	iSum	金额	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
395	1	ccusPerson	联系人	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
396	1	cshipAddress	送货地址	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
397	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
398	1	cVerifer	审核	string	16	120	left	t	t	f	f	f			t	2026-06-08 16:35:46.760112+08
399	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-08 16:35:46.760112+08
400	1	cWhcode	仓库编码	string	18	120	left	t	t	f	f	f			t	2026-06-08 16:35:46.760112+08
401	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-08 16:35:46.760112+08
402	1	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
404	1	ddate	单据日期	date	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
405	1	ccusname	客户	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
406	1	cwhname	仓库	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
407	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
408	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
409	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
410	1	iquantity	数量	string	8	60	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
411	1	iTaxUnitPrice	单价	string	9	80	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:40:19.35884+08
10	1	iSum	金额	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1088	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1089	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:18:13.762893+08
1090	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1091	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:18:13.762893+08
1092	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1093	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1094	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1095	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1096	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 13:18:13.762893+08
1097	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 13:18:13.762893+08
1098	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 13:18:13.762893+08
590	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
665	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
666	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
667	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
668	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
669	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
670	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:55:33.225282+08
747	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
748	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
749	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
750	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
751	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
628	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
629	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
630	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
631	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
632	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
633	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
634	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
635	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
636	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:54.726734+08
752	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
753	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
776	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
1893	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 12:06:59.289526+08
455	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-08 17:13:38.866472+08
1099	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 13:18:13.762893+08
1101	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1102	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1103	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1104	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1105	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1106	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1894	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-13 12:06:59.289526+08
1895	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1711	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1442	2	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1443	2	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1444	2	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1975	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1107	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1108	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:44:36.85065+08
1109	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1110	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:44:36.85065+08
1111	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1112	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1113	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1114	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1115	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 13:44:36.85065+08
1116	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 13:44:36.85065+08
9	1	iTaxUnitPrice	单价	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1177	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	count	\N	t	2026-06-11 14:05:18.360467+08
1178	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1179	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1180	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1181	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1182	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1183	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1184	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:05:18.360467+08
1185	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1186	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:05:18.360467+08
1187	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1188	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1189	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1190	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1191	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 14:05:18.360467+08
1192	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 14:05:18.360467+08
754	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
755	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
756	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
757	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
76	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
77	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
78	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
569	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
570	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
571	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
572	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
573	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
574	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
575	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
576	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
577	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
777	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
778	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
779	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
780	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
1001	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1002	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
125	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
126	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
127	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
128	30006	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
129	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
130	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1035	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1037	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1038	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1039	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1040	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1041	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1042	30006	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1043	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1044	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1045	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1046	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1047	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1048	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1049	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 13:16:14.026065+08
1003	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1004	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1005	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1006	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1007	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1009	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1010	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1011	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1012	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1013	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1014	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:41.740473+08
1016	30006	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1024	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1025	30006	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1026	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1027	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1028	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1029	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
1030	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:57.258057+08
131	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
132	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
133	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
134	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
135	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
764	30006	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
578	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
765	30006	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
766	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
767	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:45.237579+08
2140	30006	序号	序号	string	1	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2141	30006	日期	日期	string	2	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2142	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2143	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2144	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2145	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2146	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2147	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
579	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
580	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
581	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
583	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
584	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
585	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:42:02.753371+08
586	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
587	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
588	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
589	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
591	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
592	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
593	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
594	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
595	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
596	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
1193	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 14:05:18.360467+08
1194	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 14:05:18.360467+08
1195	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 14:05:18.360467+08
1176	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1196	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	count	\N	t	2026-06-11 14:07:07.448559+08
1197	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1198	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1199	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1200	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1201	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1202	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1203	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:07:07.448559+08
1204	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1205	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:07:07.448559+08
1206	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1207	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1208	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
2007	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-25 13:05:49.086986+08
2008	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-25 13:05:49.086986+08
2009	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1209	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
597	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
598	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
599	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
1381	40004	QMJCJE	期末金额	string	0	120	left	t	t	f	f	f		\N	t	2026-06-11 20:56:02.607763+08
1210	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 14:07:07.448559+08
1211	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 14:07:07.448559+08
1212	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 14:07:07.448559+08
1140	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1141	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1142	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1143	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1144	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1155	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 14:02:21.270832+08
1156	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 14:02:21.270832+08
603	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:54:02.400078+08
758	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
759	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
760	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
761	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
762	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
763	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 09:42:23.188314+08
1238	30002	序号	序号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1239	30002	日期	日期	string	2	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1240	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1241	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1242	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1908	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1909	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1910	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1911	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1912	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1434	2	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1157	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 14:02:21.270832+08
1117	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 13:44:36.85065+08
1118	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 13:44:36.85065+08
1119	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 13:44:36.85065+08
1120	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	count	\N	t	2026-06-11 13:50:36.195191+08
1121	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1122	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1123	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1124	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1125	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1126	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1127	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:50:36.195191+08
1128	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1129	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:50:36.195191+08
1130	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
391	1	iquantity	数量	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
392	1	iTaxUnitPrice	单价	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
394	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:35:46.760112+08
11	1	ccusAbbName	客户简称	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
12	1	ccusPerson	联系人	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1913	30002	序号	序号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1914	30002	日期	日期	string	2	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1915	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1916	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1917	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1918	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1919	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1435	2	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1436	2	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1755	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1756	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1757	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1758	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1819	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1820	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1821	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1822	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1823	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
73	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
74	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
62	30002	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
63	30002	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
64	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
65	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
66	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
67	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
342	1	ddate	单据日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
343	1	ccusname	客户	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
344	1	cwhname	仓库	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
345	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
346	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
347	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
348	1	iquantity	数量	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
349	1	iTaxUnitPrice	单价	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
1920	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1921	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1922	30002	数量	数量	string	10	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1923	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1924	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1925	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1926	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1927	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1928	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
1929	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:37.951475+08
2089	30002	序号	序号	string	1	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2090	30002	日期	日期	string	2	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2091	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2092	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2093	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
276	40007	ccusperson	联系人	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
277	40007	cCusOAddress	地址	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
278	40007	cdcname	地区	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 10:20:12.459423+08
309	40007	iquantiy	数量	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
310	40007	iSum	金额	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:01:14.567959+08
371	40007	ddate	日期	string	0	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
372	40007	csocode	订单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
373	40007	ccuscode	客户编码	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
374	40007	ccusabbname	客户简称	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 16:28:31.690066+08
1131	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1132	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1133	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
1134	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 13:50:36.195191+08
1135	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 13:50:36.195191+08
1136	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 13:50:36.195191+08
1137	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 13:50:36.195191+08
1138	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 13:50:36.195191+08
351	1	ccusAbbName	客户简称	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
352	1	ccusPerson	联系人	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 12:51:59.238568+08
441	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
442	1	ddate	单据日期	date	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
443	1	ccusname	客户	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
444	1	cwhname	仓库	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
454	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
456	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-08 17:13:38.866472+08
2094	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2095	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2096	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2097	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2098	30002	数量	数量	string	10	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2099	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2100	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2101	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2148	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2149	30006	数量	数量	string	10	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2150	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2151	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2152	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2153	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2154	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2155	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
2156	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	f	2026-06-30 09:52:14.036273+08
68	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
69	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
70	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
457	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-08 17:13:38.866472+08
458	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-08 17:13:38.866472+08
459	1	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-08 17:13:38.866472+08
1063	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:16:21.066317+08
1064	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
71	30002	数量	数量	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
72	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
75	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
600	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
601	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
602	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 16:53:44.596552+08
1065	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1066	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1067	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1068	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1069	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1070	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:16:21.066317+08
1071	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1072	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 13:16:21.066317+08
1073	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1074	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1075	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1076	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1077	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 13:16:21.066317+08
1078	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 13:16:21.066317+08
1079	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 13:16:21.066317+08
1080	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 13:16:21.066317+08
1081	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 13:16:21.066317+08
1082	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1084	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1085	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1086	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1087	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 13:18:13.762893+08
1158	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	count	\N	t	2026-06-11 14:03:04.36197+08
1159	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1160	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1161	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1162	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1163	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1164	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1165	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:03:04.36197+08
1166	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1167	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-11 14:03:04.36197+08
1168	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1169	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1170	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1171	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-11 14:03:04.36197+08
1172	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-11 14:03:04.36197+08
1173	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-11 14:03:04.36197+08
1174	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-11 14:03:04.36197+08
1175	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 14:03:04.36197+08
1213	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-11 14:07:07.448559+08
1214	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-11 14:07:07.448559+08
1510	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	count	\N	t	2026-06-13 09:05:36.998057+08
1511	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1512	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1513	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1514	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1515	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1516	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1517	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	t	2026-06-13 09:05:36.998057+08
1518	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1519	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	t	2026-06-13 09:05:36.998057+08
1520	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1521	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1522	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1523	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1524	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			t	2026-06-13 09:05:36.998057+08
1525	1	iNum	件数	number	17	120	left	t	t	f	f	f			t	2026-06-13 09:05:36.998057+08
1526	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			t	2026-06-13 09:05:36.998057+08
1527	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			t	2026-06-13 09:05:36.998057+08
1528	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 09:05:36.998057+08
1835	1	cdlcode	发货单号	string	1	120	left	t	t	f	f	t	count	\N	f	2026-06-13 11:06:07.056201+08
1836	1	ddate	单据日期	date	2	120	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1837	1	ccusname	客户	string	3	120	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1838	1	cwhname	仓库	string	4	120	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1839	1	cinvcode	存货编码	string	5	120	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1840	1	cinvname	存货名称	string	6	120	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1841	1	cinvstd	存货型号	string	7	120	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1842	1	iquantity	数量	number	8	60	left	t	t	f	f	t	sum	\N	f	2026-06-13 11:06:07.056201+08
1843	1	iTaxUnitPrice	单价	number	9	80	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1844	1	iSum	金额	money	10	90	left	t	t	f	f	t	sum	\N	f	2026-06-13 11:06:07.056201+08
1845	1	cusAbbName	客户简称	string	11	120	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1846	1	ccusPerson	联系人	string	12	60	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1847	1	cshipAddress	送货地址	string	13	200	left	t	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1848	1	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1849	1	cVerifier	审核	string	16	60	left	t	t	f	f	f			f	2026-06-13 11:06:07.056201+08
1850	1	iNum	件数	number	17	120	left	t	t	f	f	f			f	2026-06-13 11:06:07.056201+08
1851	1	cWhcode	仓库编码	string	18	60	left	t	t	f	f	f			f	2026-06-13 11:06:07.056201+08
1852	1	dCreateSystime	创建日期	date	19	120	left	t	t	f	f	f			f	2026-06-13 11:06:07.056201+08
1853	1	cus.iid		string	901	120	left	f	t	f	f	f		\N	f	2026-06-13 11:06:07.056201+08
1563	20002	年月	年月	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:06:07.143067+08
1564	20002	cwhName	仓库名称	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:06:07.143067+08
1565	20002	cInvCName	存货分类	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:06:07.143067+08
1566	20002	cInvStd	存货型号	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:06:07.143067+08
1567	20002	iquantity	数量	string	0	120	left	t	t	f	f	f		\N	f	2026-06-13 09:06:07.143067+08
1243	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1244	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1245	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1246	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1247	30002	数量	数量	string	10	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1248	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1249	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1250	30002	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1251	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1252	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1253	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1254	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	t	2026-06-11 20:28:44.973083+08
1896	30002	序号	序号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1897	30002	日期	日期	string	2	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1898	30002	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1899	30002	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1900	30002	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1901	30002	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1902	30002	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1903	30002	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1904	30002	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1905	30002	数量	数量	string	10	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1906	30002	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
1907	30002	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-15 16:10:29.616217+08
487	3	dl.ddate	单据日期	string	15	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
489	3	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
490	3	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:08.762179+08
482	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
483	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
484	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
485	3	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
486	3	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
522	3	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
523	3	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
524	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
525	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
526	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
527	3	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
528	3	仓库	仓库	string	8	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
46	3	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
506	3	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
507	3	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
508	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
509	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
510	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:16:22.60677+08
2102	30002	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2103	30002	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2104	30002	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
2105	30002	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	f	2026-06-27 11:26:09.214036+08
43	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
44	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
45	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
479	3	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
480	3	仓库	仓库	string	8	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
481	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:15:07.955009+08
521	3	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 13:17:51.032185+08
1387	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1388	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1389	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1390	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1391	3	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1392	3	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1393	3	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1394	3	仓库	仓库	string	8	120	left	f	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1395	3	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1396	3	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1397	3	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1398	3	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1399	3	数量	数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1400	3	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1401	3	som.ddate	单据日期	string	15	120	left	f	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1402	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-12 22:17:40.534996+08
1416	3	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1417	3	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1418	3	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1419	3	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
1431	3	cus.iid		string	902	120	left	f	t	f	f	f		\N	t	2026-06-12 22:20:38.035467+08
29	2	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
30	2	发货地址	发货地址	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1693	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1694	2	dcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1805	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:03:31.313789+08
1881	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1882	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1883	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1884	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1885	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1886	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1887	2	iquantity	数量	number	13	120	left	t	t	f	f	t	sum	\N	t	2026-06-13 12:06:59.289526+08
1888	2	iSum	金额	number	14	120	left	t	t	f	f	t	sum	\N	t	2026-06-13 12:06:59.289526+08
1889	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1890	2	ddate	单据日期	date	16	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1891	2	iNum	件数	number	17	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1892	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 12:06:59.289526+08
1767	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1806	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:03:31.313789+08
1807	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1808	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1809	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1810	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 11:03:31.313789+08
1811	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 11:03:31.313789+08
1812	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-13 11:03:31.313789+08
1813	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1875	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1876	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1445	2	金额	金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1446	2	发货地址	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1447	2	单据日期	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1448	2	件数	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1449	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1712	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1713	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1714	2	dcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1877	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1878	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1715	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1716	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1717	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
708	2	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
709	2	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
710	2	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
711	2	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
712	2	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
725	2	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
2026	2	iNum	件数	number	17	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
982	30006	序号	序号	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
16	2	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
983	30006	日期	日期	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
984	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
985	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
986	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
987	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
988	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 10:12:32.539774+08
1824	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1825	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1826	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:05:34.615688+08
1827	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:05:34.615688+08
1697	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1698	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1879	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1880	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 12:06:59.289526+08
1779	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1780	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1781	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1782	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1783	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1784	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:02:26.617613+08
1785	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:02:26.617613+08
1786	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1772	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1773	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1774	2	dcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1737	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1738	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1739	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1740	2	cInvTopCls	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1741	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1742	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1743	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1744	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 10:57:57.117666+08
1745	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 10:57:57.117666+08
1746	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
1747	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
27	2	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1748	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:57.117666+08
692	2	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
693	2	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
1699	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1700	2	cInvTopCls	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1701	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1702	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1703	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1704	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 10:57:02.658047+08
1705	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 10:57:02.658047+08
1706	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1707	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1761	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1762	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1763	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1764	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:00:13.270716+08
1765	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:00:13.270716+08
1814	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
694	2	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
1479	2	件数	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
689	2	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
716	2	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
717	2	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
718	2	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
719	2	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
720	2	发货地址	发货地址	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
721	2	单据日期	单据日期	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
722	2	件数	件数	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
723	2	cus.iid		string	901	120	left	f	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
695	2	仓库	仓库	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
696	2	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
697	2	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
698	2	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
1692	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1803	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1804	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
735	2	存货名称	存货名称	string	12	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
736	2	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
737	2	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
738	2	发货地址	发货地址	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
739	2	单据日期	单据日期	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
1432	2	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1433	2	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-12 22:21:42.068026+08
1465	2	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1466	2	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1467	2	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1468	2	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
28	2	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
1555	2	存货分类	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1556	2	存货名称	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1854	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1855	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1856	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1857	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1858	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1859	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1860	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1861	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1862	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1863	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1864	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1865	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1866	2	iquantity	数量	string	13	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:07:35.342051+08
1867	2	iSum	金额	string	14	120	left	t	t	f	f	t	count	\N	t	2026-06-13 11:07:35.342051+08
1868	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1869	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1870	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1871	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 11:07:35.342051+08
1872	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 11:07:35.342051+08
1873	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-13 11:07:35.342051+08
1874	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 11:07:35.342051+08
1968	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1969	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1970	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1971	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1972	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1973	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1974	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
726	2	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
727	2	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
728	2	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
729	2	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
1728	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1778	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
17	2	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
18	2	地区	地区	string	3	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
19	2	客户经理	客户经理	string	4	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
20	2	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
21	2	客户简称	客户简称	string	6	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
22	2	联系人	联系人	string	7	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
23	2	仓库	仓库	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
24	2	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
25	2	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
26	2	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-05 18:01:12.77891+08
713	2	仓库	仓库	string	8	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
714	2	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
715	2	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
701	2	金额	金额	string	14	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
702	2	发货地址	发货地址	string	15	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
703	2	单据日期	单据日期	string	16	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
704	2	件数	件数	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
1787	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1789	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 11:02:26.617613+08
1790	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 11:02:26.617613+08
1791	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-13 11:02:26.617613+08
1792	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 11:02:26.617613+08
1793	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1794	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1795	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1796	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 11:03:31.313789+08
1695	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1696	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1708	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:02.658047+08
1931	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1932	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1933	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1934	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1935	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1936	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1937	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1938	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1939	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1940	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1941	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1942	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1943	2	iquantity	数量	number	13	120	left	t	t	f	f	t	sum	\N	t	2026-06-17 17:12:58.516065+08
1944	2	iSum	金额	number	14	120	left	t	t	f	f	t	sum	\N	t	2026-06-17 17:12:58.516065+08
1945	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1946	2	ddate	单据日期	date	16	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1947	2	iNum	件数	number	17	120	left	t	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
1948	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-17 17:12:58.516065+08
1949	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-17 17:12:58.516065+08
1950	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-17 17:12:58.516065+08
1951	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-17 17:12:58.516065+08
706	2	年	年	string	1	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
707	2	月	月	string	2	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:05:44.20326+08
732	2	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
733	2	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
734	2	存货分类	存货分类	string	11	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
1718	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1719	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1720	2	cInvTopCls	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1721	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 10:57:42.29935+08
1828	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1829	2	ddate	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1830	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1831	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 11:05:34.615688+08
1832	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 11:05:34.615688+08
1833	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-13 11:05:34.615688+08
1834	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 11:05:34.615688+08
1768	2	iNum	件数	string	17	120	left	t	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1769	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-13 11:00:13.270716+08
1770	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-13 11:00:13.270716+08
1478	2	单据日期	单据日期	string	16	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1480	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
1545	2	年	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1546	2	月	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1547	2	地区	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1548	2	客户经理	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1549	2	客户名称	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1550	2	客户简称	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1551	2	联系人	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1552	2	仓库	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1553	2	存货顶级分类	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1554	2	存货分类编码	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-13 09:05:58.581775+08
1976	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1977	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1978	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1979	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1980	2	iquantity	数量	number	13	120	left	t	t	f	f	t	sum	\N	t	2026-06-25 13:02:48.36055+08
1981	2	iSum	金额	number	14	120	left	t	t	f	f	t	sum	\N	t	2026-06-25 13:02:48.36055+08
1982	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1983	2	ddate	单据日期	date	16	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1984	2	iNum	件数	number	17	120	left	t	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1985	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-25 13:02:48.36055+08
1986	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-25 13:02:48.36055+08
1987	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-25 13:02:48.36055+08
1988	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-25 13:02:48.36055+08
1989	2	year	年	string	1	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1990	2	month	月	string	2	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1991	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1992	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1993	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1994	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1995	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1996	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1997	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1998	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
1999	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
2000	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
2001	2	iquantity	数量	number	13	120	left	t	t	f	f	t	sum	\N	t	2026-06-25 13:05:49.086986+08
2002	2	iSum	金额	number	14	120	left	t	t	f	f	t	sum	\N	t	2026-06-25 13:05:49.086986+08
2003	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
2004	2	ddate	单据日期	date	16	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
2005	2	iNum	件数	number	17	120	left	t	t	f	f	f		\N	t	2026-06-25 13:05:49.086986+08
2006	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-25 13:05:49.086986+08
740	2	件数	件数	string	17	120	left	t	t	f	f	f	\N	\N	t	2026-06-10 08:42:15.884096+08
700	2	数量	数量	string	13	120	left	t	t	f	f	f	\N	\N	t	2026-06-09 17:04:11.59856+08
2010	2	year	年	number	1	60	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2011	2	month	月	number	2	60	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2012	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2013	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2014	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2015	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2016	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2017	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2018	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2019	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2020	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2021	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2022	2	iquantity	数量	number	13	120	left	t	t	f	f	t	sum	\N	t	2026-06-25 13:06:16.200556+08
2023	2	iSum	金额	number	14	120	left	t	t	f	f	t	sum	\N	t	2026-06-25 13:06:16.200556+08
2024	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2025	2	ddate	单据日期	date	16	120	left	t	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2027	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-25 13:06:16.200556+08
2028	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-25 13:06:16.200556+08
2029	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-25 13:06:16.200556+08
2030	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-25 13:06:16.200556+08
2031	2	year	年	number	1	60	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2032	2	month	月	number	2	60	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2033	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2034	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2035	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2036	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2037	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2038	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2039	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2040	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2041	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2042	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2043	2	iquantity	数量	number	13	120	left	t	t	f	f	t	sum	\N	t	2026-06-26 13:17:36.786163+08
2044	2	iSum	金额	number	14	120	left	t	t	f	f	t	sum	\N	t	2026-06-26 13:17:36.786163+08
2045	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2046	2	ddate	单据日期	date	16	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2047	2	iNum	件数	number	17	120	left	t	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
2048	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		t	2026-06-26 13:17:36.786163+08
2049	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			t	2026-06-26 13:17:36.786163+08
2050	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			t	2026-06-26 13:17:36.786163+08
2051	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-26 13:17:36.786163+08
1771	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	t	2026-06-13 11:00:13.270716+08
1477	2	发货地址	发货地址	string	15	120	left	t	t	f	f	f		\N	t	2026-06-13 09:02:01.488125+08
2052	2	year	年	number	1	60	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2053	2	month	月	number	2	60	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2054	2	cdcname	地区	string	3	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2055	2	cpersonname	客户经理	string	4	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2056	2	cCusName	客户开票名称	string	5	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2057	2	cCusAbbName	客户简称	string	6	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2058	2	cCusPerson	联系人	string	7	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2059	2	cwhName	仓库	string	8	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2060	2	cInvTopClsName	存货顶级分类	string	9	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2061	2	cInvCCode	存货分类编码	string	10	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2062	2	cInvCName	存货分类	string	11	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2063	2	cInvName	存货名称	string	12	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2064	2	iquantity	数量	number	13	120	left	t	t	f	f	t	sum	\N	f	2026-06-27 11:24:25.48937+08
2065	2	iSum	金额	number	14	120	left	t	t	f	f	t	sum	\N	f	2026-06-27 11:24:25.48937+08
2066	2	cShipAddress	发货地址	string	15	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2067	2	ddate	单据日期	date	16	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2068	2	iNum	件数	number	17	120	left	t	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2069	2	cdlcode	发货单号	string	19	120	left	t	t	f	f	t	count		f	2026-06-27 11:24:25.48937+08
2070	2	cmaker	制单人	string	20	120	left	t	t	f	f	f			f	2026-06-27 11:24:25.48937+08
2071	2	cpersoncode	员工编码	string	21	120	left	t	f	f	f	f			f	2026-06-27 11:24:25.48937+08
2072	2	cus.iid		string	901	120	left	f	t	f	f	f		\N	f	2026-06-27 11:24:25.48937+08
2123	30006	序号	序号	string	1	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2124	30006	日期	日期	string	2	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2125	30006	方向(1入0结-1出)	方向(1入0结-1出)	string	3	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2126	30006	业务类型	业务类型	string	4	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2127	30006	单据编号	单据编号	string	5	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2128	30006	仓库编码	仓库编码	string	6	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2129	30006	存货编码	存货编码	string	7	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2130	30006	存货名称	存货名称	string	8	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2131	30006	存货型号	存货型号	string	9	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2132	30006	数量	数量	string	10	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2133	30006	成本单价	成本单价	string	11	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2134	30006	成本金额	成本金额	string	12	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2135	30006	结存数量	结存数量	string	13	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2136	30006	结存金额	结存金额	string	14	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2137	30006	单据来源	单据来源	string	15	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2138	30006	成本计算	成本计算	string	16	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
2139	30006	本单金额	本单金额	string	17	120	left	t	t	f	f	f		\N	t	2026-06-30 09:51:41.76193+08
\.


--
-- Data for Name: erp_rpt_field_permission; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_field_permission (id, report_id, field_name, principal_type, principal_id, is_visible, created_at) FROM stdin;
\.


--
-- Data for Name: erp_rpt_filter; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_filter (id, report_id, field_name, label, operator, default_value, control_type, options_query, sort_order, is_required, is_deleted, created_at) FROM stdin;
30	30002					text	\N	0	f	t	2026-06-05 18:01:12.77891+08
47	40004	开始日期	开始日期	=		text	\N	0	f	t	2026-06-05 18:01:12.77891+08
48	40004	开始日期	开始日期	=		text	\N	0	f	t	2026-06-05 18:01:12.77891+08
37	30004	iMonth	iMonth	=	12	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
38	30004	iMonth	iMonth	=	1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
39	30004	iMonth	iMonth	=	3	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
40	30004	iYear	iYear	=	-1	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
1	1	ddate	ddate	>=	2016-02-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
49	40004	结束日期	结束日期	=		text	\N	1	f	t	2026-06-05 18:01:12.77891+08
50	40004	结束日期	结束日期	=		text	\N	1	f	t	2026-06-05 18:01:12.77891+08
25	10002	dl.ddate	dl.ddate	>=	2016-05-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
26	10002	dl.ddate	dl.ddate	<=	2017-02-25	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
27	10002	dl.ddate	dl.ddate	>=	2016-10-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
28	10002	dl.ddate	dl.ddate	<=	2016-10-31	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
2	1	ddate	ddate	>=	2018-10-1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
56	40007	invcode1	invcode1	=	0100001	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
51	40005	开始日期	开始日期	=		text	\N	0	f	t	2026-06-05 18:01:12.77891+08
52	40005	开始日期	开始日期	=		text	\N	0	f	t	2026-06-05 18:01:12.77891+08
53	40005	开始日期	开始日期	=	2019-1-1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
54	40005	结束日期	结束日期	=		text	\N	1	f	t	2026-06-05 18:01:12.77891+08
55	40005	结束日期	结束日期	=		text	\N	1	f	t	2026-06-05 18:01:12.77891+08
316	30004	iMonth	iMonth	=	5	text	\N	0	f	f	2026-06-13 09:08:04.412237+08
317	30004	iYear	iYear	=	2026	text	\N	1	f	f	2026-06-13 09:08:04.412237+08
31	30003	iMonth	iMonth	=	1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
32	30003	iMonth	iMonth	=	7	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
3	1	ddate	ddate	>=	2016-1-1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
4	1	cus.ccusname	cus.ccusname	like	得力集团有限公司	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
5	1	cus.ccusname	cus.ccusname	like	南潮	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
126	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-08 16:40:19.35884+08
127	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-08 16:40:19.35884+08
57	40007	invcode1	invcode1	=		text	\N	0	f	t	2026-06-05 18:01:12.77891+08
58	40007	invcode1	invcode1	=	0100000	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
59	40007	invcode2	invcode2	=	0200000	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
60	40007	invcode2	invcode2	=		text	\N	1	f	t	2026-06-05 18:01:12.77891+08
61	40007	invcode2	invcode2	=	0189009	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
62	40007	date1	date1	=	2019-1-1	text	\N	2	f	t	2026-06-05 18:01:12.77891+08
29	10002	dl.ddate	dl.ddate	>=	2017-02-01	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
33	30003	iMonth	iMonth	=	9	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
34	30003	cusCode	cusCode	=		text	\N	1	f	t	2026-06-05 18:01:12.77891+08
35	30003	cusCode	cusCode	=	0531GR	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
36	30003	cusName	cusName	=		text	\N	2	f	t	2026-06-05 18:01:12.77891+08
41	30005	MonthStart	MonthStart	=	1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
42	30005	MonthStart	MonthStart	=	1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
43	30005	MonthStart	MonthStart	=	5	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
44	30005	MonthEnd	MonthEnd	=	5	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
45	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
46	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
207	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	t	2026-06-10 09:48:18.185372+08
321	30005	MonthStart	MonthStart	=	1	text	\N	0	f	f	2026-06-13 09:08:19.973521+08
322	30005	MonthStart	MonthStart	=	1	text	\N	0	f	f	2026-06-13 09:08:19.973521+08
323	30005	MonthStart	MonthStart	=	5	text	\N	0	f	f	2026-06-13 09:08:19.973521+08
324	30005	MonthEnd	MonthEnd	=	5	text	\N	1	f	f	2026-06-13 09:08:19.973521+08
325	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	f	2026-06-13 09:08:19.973521+08
318	30003	iMonth	iMonth	=	5	text	\N	0	f	f	2026-06-13 09:08:12.826753+08
319	30003	cusCode	cusCode	like		text	\N	1	f	f	2026-06-13 09:08:12.826753+08
320	30003	cusName	cusName	like		text	\N	2	f	f	2026-06-13 09:08:12.826753+08
63	40007	date1	date1	=		text	\N	2	f	t	2026-06-05 18:01:12.77891+08
64	40007	date1	date1	=	2019-01-01	text	\N	2	f	t	2026-06-05 18:01:12.77891+08
120	40007	invcode1	存货编码始于	ge	0100000	text	\N	0	f	t	2026-06-08 16:28:31.690066+08
121	40007	invcode2	存货编码止于	le	0199999	text	\N	1	f	t	2026-06-08 16:28:31.690066+08
196	30005	MonthStart	MonthStart	=	1	text	\N	0	f	t	2026-06-10 09:48:14.657889+08
197	30005	MonthStart	MonthStart	=	1	text	\N	0	f	t	2026-06-10 09:48:14.657889+08
80	40007	invcode1	invcode1	ge	0100001	text	\N	0	f	t	2026-06-06 11:24:24.281518+08
81	40007	invcode2	invcode2	le	0189009	text	\N	1	f	t	2026-06-06 11:24:24.281518+08
6	2	dl.ddate	dl.ddate	>=	2016-06-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
7	2	year(dl.ddate)	year(dl.ddate)	>=	2025	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
8	2	dl.ddate	dl.ddate	>=	2016-01-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
9	2	dl.ddate	dl.ddate	>=	2016-01-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
10	2	dl.ddate	dl.ddate	>=	2016-01-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
11	2	dl.ddate	dl.ddate	>=	2016-01-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
65	40007	date2	date2	=	2019-01-09	text	\N	3	f	t	2026-06-05 18:01:12.77891+08
66	40007	date2	date2	=		text	\N	3	f	t	2026-06-05 18:01:12.77891+08
67	40007	date2	date2	=	2019-1-9	text	\N	3	f	t	2026-06-05 18:01:12.77891+08
68	40007	invcode1	invcode1	=	0100001	text	\N	0	f	t	2026-06-06 10:59:15.353205+08
154	3	som.ddate	订单日期	>=	2026-5-1	date	\N	0	f	t	2026-06-09 13:18:33.84674+08
162	30002					text	\N	0	f	t	2026-06-09 16:42:02.753371+08
163	30002					text	\N	0	f	t	2026-06-09 16:53:44.596552+08
164	30002					text	\N	0	f	t	2026-06-09 16:54:02.400078+08
165	30002					text	\N	0	f	t	2026-06-09 16:54:54.726734+08
166	30002					text	\N	0	f	t	2026-06-09 16:55:15.903893+08
167	30002					text	\N	0	f	t	2026-06-09 16:55:33.225282+08
128	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-08 16:40:40.842467+08
129	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-08 16:40:40.842467+08
236	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 14:02:21.270832+08
69	40007	invcode1	invcode1	=		text	\N	0	f	t	2026-06-06 10:59:15.353205+08
70	40007	invcode1	invcode1	=	0100000	text	\N	0	f	t	2026-06-06 10:59:15.353205+08
134	40007	invcode1	存货编码始于	ge	0100000	text	\N	0	f	t	2026-06-09 08:37:52.702686+08
135	40007	invcode2	存货编码止于	le	0199999	text	\N	1	f	t	2026-06-09 08:37:52.702686+08
136	40007	date1	单据日期始于	ge	2026-05-01	date	\N	2	f	t	2026-06-09 08:37:52.702686+08
137	40007	date2	单据日期止于	le	2026-06-01	date	\N	3	f	t	2026-06-09 08:37:52.702686+08
237	1	ccusperson	客户经理	eq		select	\N	3	f	t	2026-06-11 14:02:21.270832+08
370	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	f	2026-06-13 11:06:07.056201+08
371	1	cus.ccusname	客户名称	like		text	\N	1	f	f	2026-06-13 11:06:07.056201+08
372	1	cus.ccuspperson	客户经理	eq		select	\N	3	f	f	2026-06-13 11:06:07.056201+08
104	40007	invcode1	存货编码始于	ge	0100000	text	\N	0	f	t	2026-06-08 11:56:16.808705+08
105	40007	invcode2	存货编码止于	le	0199999	text	\N	1	f	t	2026-06-08 11:56:16.808705+08
89	40007	invcode2	存货编码止于	le	0189009	text	\N	1	f	t	2026-06-08 09:06:52.231462+08
90	40007	@date1	单据日期始于	ge	2026-1-1	date	\N	2	f	t	2026-06-08 09:06:52.231462+08
91	40007	@date2	单据日期止于	le	2026-06-00	date	\N	3	f	t	2026-06-08 09:06:52.231462+08
92	40007	@invcode1	存货编码始于	ge	0100001	text	\N	0	f	t	2026-06-08 09:07:11.037639+08
93	40007	@invcode2	存货编码止于	le	0189009	text	\N	1	f	t	2026-06-08 09:07:11.037639+08
94	40007	@date1	单据日期始于	ge	2026-1-1	date	\N	2	f	t	2026-06-08 09:07:11.037639+08
216	30004	iMonth	iMonth	=	5	text	\N	0	f	t	2026-06-10 09:50:58.094505+08
217	30004	iYear	iYear	=	2026	text	\N	1	f	t	2026-06-10 09:50:58.094505+08
211	30003	iMonth	iMonth	=	5	text	\N	0	f	t	2026-06-10 09:49:20.225169+08
212	30003	cusCode	cusCode	like		text	\N	1	f	t	2026-06-10 09:49:20.225169+08
213	30003	cusName	cusName	like		text	\N	2	f	t	2026-06-10 09:49:20.225169+08
198	30005	MonthStart	MonthStart	=	5	text	\N	0	f	t	2026-06-10 09:48:14.657889+08
199	30005	MonthEnd	MonthEnd	=	5	text	\N	1	f	t	2026-06-10 09:48:14.657889+08
200	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	t	2026-06-10 09:48:14.657889+08
201	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	t	2026-06-10 09:48:14.657889+08
202	30005	MonthStart	MonthStart	=	1	text	\N	0	f	t	2026-06-10 09:48:18.185372+08
15	2	year(dl.ddate)	year(dl.ddate)	<=	2023	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
16	2	p.cpersonname	p.cpersonname	=	董富海	text	\N	2	f	t	2026-06-05 18:01:12.77891+08
17	2	dc.cdcname	dc.cdcname	=	济南市	text	\N	3	f	t	2026-06-05 18:01:12.77891+08
168	2	dl.ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-09 17:04:11.59856+08
169	2	year(dl.ddate)	年	>=	2026	text	\N	0	f	t	2026-06-09 17:04:11.59856+08
170	2	cus.cCusAbbName	客户简称	like	九淦	text	\N	1	f	t	2026-06-09 17:04:11.59856+08
182	2	dc.cdcname	地区	=	济南市	text	\N	3	f	t	2026-06-10 08:42:15.884096+08
366	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 11:05:34.615688+08
203	30005	MonthStart	MonthStart	=	1	text	\N	0	f	t	2026-06-10 09:48:18.185372+08
204	30005	MonthStart	MonthStart	=	5	text	\N	0	f	t	2026-06-10 09:48:18.185372+08
235	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 14:02:21.270832+08
205	30005	MonthEnd	MonthEnd	=	5	text	\N	1	f	t	2026-06-10 09:48:18.185372+08
206	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	t	2026-06-10 09:48:18.185372+08
194	40004	开始日期	开始日期	eq		date	\N	0	f	t	2026-06-10 09:46:58.893501+08
195	40004	结束日期	结束日期	eq		date	\N	1	f	t	2026-06-10 09:46:58.893501+08
214	10002	dl.ddate	dl.ddate	>=	2026-05-01	text	\N	0	f	t	2026-06-10 09:50:17.54571+08
183	40005	开始日期	开始日期	=		text	\N	0	f	t	2026-06-10 09:43:56.388044+08
184	40005	开始日期	开始日期	=		text	\N	0	f	t	2026-06-10 09:43:56.388044+08
116	1	ddate	单据日期	>=	2026-01-01	daterange	\N	0	f	t	2026-06-08 12:51:59.238568+08
117	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-08 12:51:59.238568+08
118	1	ddate	单据日期	>=	2026-01-01	daterange	\N	0	f	t	2026-06-08 12:52:11.91517+08
119	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-08 12:52:11.91517+08
124	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-08 16:35:46.760112+08
95	40007	@date2	单据日期止于	le	2026-06-00	date	\N	3	f	t	2026-06-08 09:07:11.037639+08
96	40007	@invcode1	存货编码始于	ge	0100001	text	\N	0	f	t	2026-06-08 10:19:33.906944+08
185	40005	开始日期	开始日期	=	2019-1-1	text	\N	0	f	t	2026-06-10 09:43:56.388044+08
186	40005	结束日期	结束日期	=		text	\N	1	f	t	2026-06-10 09:43:56.388044+08
187	40005	结束日期	结束日期	=		text	\N	1	f	t	2026-06-10 09:43:56.388044+08
188	40005	开始日期	开始日期	ge	2026-05*01	date	\N	0	f	t	2026-06-10 09:45:04.235179+08
189	40005	结束日期	结束日期	le	2026-06*01	date	\N	1	f	t	2026-06-10 09:45:04.235179+08
190	40005	开始日期	开始日期	ge	2026-05*01	date	\N	0	f	t	2026-06-10 09:45:20.37691+08
191	40005	结束日期	结束日期	le	2026-06*01	date	\N	1	f	t	2026-06-10 09:45:20.37691+08
99	40007	@date2	单据日期止于	le	2026-06-01	input	\N	3	f	t	2026-06-08 10:19:33.906944+08
14	2	cus.cCusAbbName	cus.cCusAbbName	like	九淦	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
178	2	dl.ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-10 08:42:15.884096+08
180	2	cus.cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-10 08:42:15.884096+08
181	2	p.cpersonname	客户经理	=	董富海	text	\N	2	f	t	2026-06-10 08:42:15.884096+08
275	2	dl.ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-12 22:21:42.068026+08
395	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-25 13:02:48.36055+08
125	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-08 16:35:46.760112+08
238	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 14:03:04.36197+08
219	30004	iMonth	iMonth	=	5	text	\N	0	f	t	2026-06-11 11:41:36.781744+08
220	30004	iYear	iYear	=	2026	text	\N	1	f	t	2026-06-11 11:41:36.781744+08
208	30003	iMonth	iMonth	=	5	text	\N	0	f	t	2026-06-10 09:49:08.889715+08
209	30003	cusCode	cusCode	like		text	\N	1	f	t	2026-06-10 09:49:08.889715+08
210	30003	cusName	cusName	like		text	\N	2	f	t	2026-06-10 09:49:08.889715+08
326	30005	MonthEnd	MonthEnd	=	12	text	\N	1	f	f	2026-06-13 09:08:19.973521+08
239	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 14:03:04.36197+08
240	1	ccusperson	客户经理	eq		select	\N	3	f	t	2026-06-11 14:03:04.36197+08
130	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-08 17:13:38.866472+08
131	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-08 17:13:38.866472+08
132	1	ccusperson	客户经理	eq		select	\N	3	f	t	2026-06-08 17:13:38.866472+08
133	1			eq		input	\N	4	f	t	2026-06-08 17:13:38.866472+08
221	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 13:16:21.066317+08
222	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 13:16:21.066317+08
100	40007	@invcode1	存货编码始于	ge	0100000	text	\N	0	f	t	2026-06-08 10:20:12.459423+08
101	40007	@invcode2	存货编码止于	le	0199999	text	\N	1	f	t	2026-06-08 10:20:12.459423+08
102	40007	@date1	单据日期始于	ge	2026-04-01	input	\N	2	f	t	2026-06-08 10:20:12.459423+08
192	40004	开始日期	开始日期	eq		date	\N	0	f	t	2026-06-10 09:46:35.966377+08
193	40004	结束日期	结束日期	eq		date	\N	1	f	t	2026-06-10 09:46:35.966377+08
252	40004	sDate	开始日期	eq		date	\N	0	f	t	2026-06-11 20:31:11.425024+08
396	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-25 13:02:48.36055+08
397	2	cdcname	地区	like		text	\N	3	f	t	2026-06-25 13:02:48.36055+08
398	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-25 13:05:49.086986+08
410	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-26 13:17:36.786163+08
411	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-26 13:17:36.786163+08
412	2	cdcname	地区	like		text	\N	3	f	t	2026-06-26 13:17:36.786163+08
340	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 10:57:42.29935+08
403	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-25 13:06:16.200556+08
253	40004	eDate	结束日期	eq		date	\N	1	f	t	2026-06-11 20:31:11.425024+08
223	1	ccusperson	客户经理	eq		select	\N	3	f	t	2026-06-11 13:16:21.066317+08
224	1			eq		input	\N	4	f	t	2026-06-11 13:16:21.066317+08
225	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 13:18:13.762893+08
226	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 13:18:13.762893+08
256	40004	sDate	开始日期	eq		input	\N	0	f	t	2026-06-11 20:46:50.618099+08
257	40004	eDate	结束日期	eq		input	\N	1	f	t	2026-06-11 20:46:50.618099+08
260	40004	开始日期	开始日期	eq		input	\N	0	f	t	2026-06-11 20:56:02.607763+08
261	40004	结束日期	结束日期	eq		input	\N	1	f	t	2026-06-11 20:56:02.607763+08
215	10002	dl.ddate	dl.ddate	>=	2026-05-01	text	\N	0	f	t	2026-06-10 09:50:32.808076+08
218	10002	dl.ddate	dl.ddate	>=	2026-05-01	text	\N	0	f	t	2026-06-10 17:27:51.230203+08
230	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 13:44:36.85065+08
254	40004	sDate	开始日期	eq		input	\N	0	f	t	2026-06-11 20:31:54.04585+08
255	40004	eDate	结束日期	eq		input	\N	1	f	t	2026-06-11 20:31:54.04585+08
258	40004	sDate	开始日期	eq		input	\N	0	f	t	2026-06-11 20:48:25.355091+08
259	40004	eDate	结束日期	eq		input	\N	1	f	t	2026-06-11 20:48:25.355091+08
251	10002	dl.ddate	dl.ddate	>=	2026-05-01	text	\N	0	f	t	2026-06-11 20:28:09.463658+08
365	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 11:05:34.615688+08
367	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 11:05:34.615688+08
278	2	p.cpersonname	客户经理	=		select	\N	2	f	t	2026-06-12 22:21:42.068026+08
231	1	ccusperson	客户经理	eq		select	\N	3	f	t	2026-06-11 13:44:36.85065+08
232	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 13:50:36.195191+08
233	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 13:50:36.195191+08
234	1	ccusperson	客户经理	eq		select	\N	3	f	t	2026-06-11 13:50:36.195191+08
244	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 14:07:07.448559+08
245	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 14:07:07.448559+08
269	40007	date2	单据日期止于	eq	2026-06-01	input	\N	3	f	t	2026-06-12 22:19:42.211335+08
71	40007	invcode2	invcode2	=	0200000	text	\N	1	f	t	2026-06-06 10:59:15.353205+08
72	40007	invcode2	invcode2	=		text	\N	1	f	t	2026-06-06 10:59:15.353205+08
73	40007	invcode2	invcode2	=	0189009	text	\N	1	f	t	2026-06-06 10:59:15.353205+08
74	40007	date1	date1	=	2019-1-1	text	\N	2	f	t	2026-06-06 10:59:15.353205+08
75	40007	date1	date1	=		text	\N	2	f	t	2026-06-06 10:59:15.353205+08
76	40007	date1	date1	=	2019-01-01	text	\N	2	f	t	2026-06-06 10:59:15.353205+08
77	40007	date2	date2	=	2019-01-09	text	\N	3	f	t	2026-06-06 10:59:15.353205+08
78	40007	date2	date2	=		text	\N	3	f	t	2026-06-06 10:59:15.353205+08
79	40007	date2	date2	=	2019-1-9	text	\N	3	f	t	2026-06-06 10:59:15.353205+08
82	40007	date1	date1	ge	2026-1-1	date	\N	2	f	t	2026-06-06 11:24:24.281518+08
83	40007	date2	date2	le	2026-06-00	date	\N	3	f	t	2026-06-06 11:24:24.281518+08
84	40007	invcode1	存货编码始于	ge	0100001	text	\N	0	f	t	2026-06-06 11:35:56.286467+08
85	40007	invcode2	存货编码止于	le	0189009	text	\N	1	f	t	2026-06-06 11:35:56.286467+08
86	40007	date1	单据日期始于	ge	2026-1-1	date	\N	2	f	t	2026-06-06 11:35:56.286467+08
87	40007	date2	单据日期止于	le	2026-06-00	date	\N	3	f	t	2026-06-06 11:35:56.286467+08
88	40007	invcode1	存货编码始于	ge	0100001	text	\N	0	f	t	2026-06-08 09:06:52.231462+08
106	40007	date1	单据日期始于	ge	2026-04-01	input	\N	2	f	t	2026-06-08 11:56:16.808705+08
107	40007	date2	单据日期止于	le	2026-06-01	input	\N	3	f	t	2026-06-08 11:56:16.808705+08
122	40007	date1	单据日期始于	ge	2026-05-01	date	\N	2	f	t	2026-06-08 16:28:31.690066+08
123	40007	date2	单据日期止于	le	2026-06-01	date	\N	3	f	t	2026-06-08 16:28:31.690066+08
246	1	cus.ccuspperson	客户经理	eq		select	\N	3	f	t	2026-06-11 14:07:07.448559+08
279	2	dc.cdcname	地区	=		text	\N	3	f	t	2026-06-12 22:21:42.068026+08
171	2	p.cpersonname	客户经理	=	董富海	text	\N	2	f	t	2026-06-09 17:04:11.59856+08
352	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 11:00:13.270716+08
378	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 12:06:59.289526+08
379	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 12:06:59.289526+08
380	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 12:06:59.289526+08
382	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 12:06:59.289526+08
384	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-17 17:12:58.516065+08
385	2	year	年	>=	2026	text	\N	0	f	t	2026-06-17 17:12:58.516065+08
386	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-17 17:12:58.516065+08
97	40007	@invcode2	存货编码止于	le	0189009	text	\N	1	f	t	2026-06-08 10:19:33.906944+08
98	40007	@date1	单据日期始于	ge	2026-04-01	input	\N	2	f	t	2026-06-08 10:19:33.906944+08
103	40007	@date2	单据日期止于	le	2026-06-01	input	\N	3	f	t	2026-06-08 10:20:12.459423+08
108	40007	invcode1	存货编码始于	ge	0100000	text	\N	0	f	t	2026-06-08 12:01:14.567959+08
109	40007	invcode2	存货编码止于	le	0199999	text	\N	1	f	t	2026-06-08 12:01:14.567959+08
110	40007	date1	单据日期始于	ge	2026-04-01	date	\N	2	f	t	2026-06-08 12:01:14.567959+08
111	40007	date2	单据日期止于	le	2026-06-01	date	\N	3	f	t	2026-06-08 12:01:14.567959+08
266	40007	invcode1	存货编码始于	eq	0100000	text	\N	0	f	t	2026-06-12 22:19:42.211335+08
267	40007	invcode2	存货编码止于	eq	0199999	text	\N	1	f	t	2026-06-12 22:19:42.211335+08
268	40007	date1	单据日期始于	eq	2026-05-01	input	\N	2	f	t	2026-06-12 22:19:42.211335+08
270	40007		客户经理	eq		select	\N	5	f	t	2026-06-12 22:19:42.211335+08
280	40007	invcode1	存货编码始于	eq	0100000	text	\N	0	f	t	2026-06-13 08:53:31.481622+08
281	40007	invcode2	存货编码止于	eq	0199999	text	\N	1	f	t	2026-06-13 08:53:31.481622+08
282	40007	date1	单据日期始于	eq	2026-05-01	input	\N	2	f	t	2026-06-13 08:53:31.481622+08
283	40007	date2	单据日期止于	eq	2026-06-01	input	\N	3	f	t	2026-06-13 08:53:31.481622+08
284	40007		客户经理	eq		select	\N	5	f	t	2026-06-13 08:53:31.481622+08
294	40007	invcode1	存货编码始于	eq	0100000	text	\N	0	f	f	2026-06-13 09:05:27.163472+08
295	40007	invcode2	存货编码止于	eq	0199999	text	\N	1	f	f	2026-06-13 09:05:27.163472+08
296	40007	date1	单据日期始于	eq	2026-05-01	input	\N	2	f	f	2026-06-13 09:05:27.163472+08
297	40007	date2	单据日期止于	eq	2026-06-01	input	\N	3	f	f	2026-06-13 09:05:27.163472+08
298	40007		客户经理	eq		select	\N	5	f	f	2026-06-13 09:05:27.163472+08
311	40004	开始日期	开始日期	eq		input	\N	0	f	f	2026-06-13 09:07:08.552179+08
312	40004	结束日期	结束日期	eq		input	\N	1	f	f	2026-06-13 09:07:08.552179+08
313	10002	dl.ddate	dl.ddate	>=	2026-05-01	text	\N	0	f	f	2026-06-13 09:07:15.306969+08
314	40005	开始日期	开始日期	ge	2026-05*01	date	\N	0	f	f	2026-06-13 09:07:21.501422+08
315	40005	结束日期	结束日期	le	2026-06*01	date	\N	1	f	f	2026-06-13 09:07:21.501422+08
227	1	ccusperson	客户经理	eq		select	\N	3	f	t	2026-06-11 13:18:13.762893+08
228	1			eq		input	\N	4	f	t	2026-06-11 13:18:13.762893+08
229	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 13:44:36.85065+08
241	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-11 14:05:18.360467+08
242	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-11 14:05:18.360467+08
243	1	p.cpersonName	客户经理	eq		select	\N	3	f	t	2026-06-11 14:05:18.360467+08
299	1	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 09:05:36.998057+08
300	1	cus.ccusname	客户名称	like		text	\N	1	f	t	2026-06-13 09:05:36.998057+08
301	1	cus.ccuspperson	客户经理	eq		select	\N	3	f	t	2026-06-13 09:05:36.998057+08
341	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 10:57:42.29935+08
306	2	dl.ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 09:05:58.581775+08
307	2	year(dl.ddate)	年	>=	2026	text	\N	0	f	t	2026-06-13 09:05:58.581775+08
308	2	cus.cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 09:05:58.581775+08
13	2	year(dl.ddate)	year(dl.ddate)	>=	2022	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
172	2	dc.cdcname	地区	=	济南市	text	\N	3	f	t	2026-06-09 17:04:11.59856+08
364	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 11:03:31.313789+08
387	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-17 17:12:58.516065+08
393	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-25 13:02:48.36055+08
394	2	year	年	ge	2026	text	\N	0	f	t	2026-06-25 13:02:48.36055+08
399	2	year	年	ge	2026	text	\N	0	f	t	2026-06-25 13:05:49.086986+08
400	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-25 13:05:49.086986+08
401	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-25 13:05:49.086986+08
402	2	cdcname	地区	like		text	\N	3	f	t	2026-06-25 13:05:49.086986+08
374	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 11:07:35.342051+08
375	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 11:07:35.342051+08
376	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 11:07:35.342051+08
377	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 11:07:35.342051+08
285	2	dl.ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 09:02:01.488125+08
286	2	year(dl.ddate)	年	>=	2026	text	\N	0	f	t	2026-06-13 09:02:01.488125+08
287	2	cus.cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 09:02:01.488125+08
368	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 11:05:34.615688+08
369	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 11:05:34.615688+08
276	2	year(dl.ddate)	年	>=	2026	text	\N	0	f	t	2026-06-12 22:21:42.068026+08
18	3	som.ddate	som.ddate	>=	2016-6-1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
277	2	cus.cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-12 22:21:42.068026+08
19	3	som.ddate	som.ddate	>=	2018	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
20	3	som.ddate	som.ddate	>=	2013-1-1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
21	3	som.ddate	som.ddate	>=	2016-1-1	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
22	3	p.cpersonname	p.cpersonname	=	李隆勋	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
23	3	dc.cdcname	dc.cdcname	!=	济南市	text	\N	1	f	t	2026-06-05 18:01:12.77891+08
155	3	p.cpersonname	客户经理	eq		text	\N	1	f	t	2026-06-09 13:18:33.84674+08
156	3	dc.cdcname	地区	!=	济南市	text	\N	1	f	t	2026-06-09 13:18:33.84674+08
157	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-09 13:18:33.84674+08
179	2	year(dl.ddate)	年	>=	2026	text	\N	0	f	t	2026-06-10 08:42:15.884096+08
335	2	dl.ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 10:57:02.658047+08
173	2	dl.ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-09 17:05:44.20326+08
174	2	year(dl.ddate)	年	>=	2026	text	\N	0	f	t	2026-06-09 17:05:44.20326+08
175	2	cus.cCusAbbName	客户简称	like	九淦	text	\N	1	f	t	2026-06-09 17:05:44.20326+08
176	2	p.cpersonname	客户经理	=	董富海	text	\N	2	f	t	2026-06-09 17:05:44.20326+08
353	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 11:00:13.270716+08
354	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 11:00:13.270716+08
309	2	p.cpersonname	客户经理	=		select	\N	2	f	t	2026-06-13 09:05:58.581775+08
310	2	dc.cdcname	地区	=		text	\N	3	f	t	2026-06-13 09:05:58.581775+08
350	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 11:00:13.270716+08
351	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 11:00:13.270716+08
342	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 10:57:42.29935+08
343	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 10:57:42.29935+08
344	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 10:57:42.29935+08
345	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 10:57:57.117666+08
346	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 10:57:57.117666+08
347	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 10:57:57.117666+08
348	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 10:57:57.117666+08
349	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 10:57:57.117666+08
288	2	p.cpersonname	客户经理	=		select	\N	2	f	t	2026-06-13 09:02:01.488125+08
289	2	dc.cdcname	地区	=		text	\N	3	f	t	2026-06-13 09:02:01.488125+08
357	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 11:02:26.617613+08
355	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 11:02:26.617613+08
356	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 11:02:26.617613+08
177	2	dc.cdcname	地区	=	济南市	text	\N	3	f	t	2026-06-09 17:05:44.20326+08
336	2	year(dl.ddate)	年	>=	2026	text	\N	0	f	t	2026-06-13 10:57:02.658047+08
337	2	cus.cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 10:57:02.658047+08
338	2	p.cpersonname	客户经理	=		select	\N	2	f	t	2026-06-13 10:57:02.658047+08
339	2	dc.cdcname	地区	=		text	\N	3	f	t	2026-06-13 10:57:02.658047+08
358	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 11:02:26.617613+08
359	2	cdcname	地区	=		text	\N	3	f	t	2026-06-13 11:02:26.617613+08
360	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 11:03:31.313789+08
361	2	year	年	>=	2026	text	\N	0	f	t	2026-06-13 11:03:31.313789+08
362	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-13 11:03:31.313789+08
363	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 11:03:31.313789+08
373	2	ddate	单据日期	between	2026-01-01	daterange	\N	0	f	t	2026-06-13 11:07:35.342051+08
404	2	year	年	ge	2026	text	\N	0	f	t	2026-06-25 13:06:16.200556+08
405	2	cCusAbbName	客户简称	like		text	\N	1	f	t	2026-06-25 13:06:16.200556+08
406	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-25 13:06:16.200556+08
407	2	cdcname	地区	like		text	\N	3	f	t	2026-06-25 13:06:16.200556+08
12	2	dl.ddate	dl.ddate	>=	2016-01-01	text	\N	0	f	t	2026-06-05 18:01:12.77891+08
381	2	cpersoncode	客户经理	=		select	\N	2	f	t	2026-06-13 12:06:59.289526+08
388	2	cdcname	地区	=		text	\N	3	f	t	2026-06-17 17:12:58.516065+08
408	2	ddate	单据日期	between		daterange	\N	0	f	t	2026-06-26 13:17:36.786163+08
409	2	year	年	ge	2026	text	\N	0	f	t	2026-06-26 13:17:36.786163+08
413	2	ddate	单据日期	between		daterange	\N	0	f	f	2026-06-27 11:24:25.48937+08
414	2	year	年	ge	2026	text	\N	0	f	f	2026-06-27 11:24:25.48937+08
415	2	cCusAbbName	客户简称	like		text	\N	1	f	f	2026-06-27 11:24:25.48937+08
416	2	cpersoncode	客户经理	=		select	\N	2	f	f	2026-06-27 11:24:25.48937+08
417	2	cdcname	地区	like		text	\N	3	f	f	2026-06-27 11:24:25.48937+08
141	3	cus.cCusAbbName	客户简称	like	金荣信	text	\N	2	f	t	2026-06-09 13:15:07.955009+08
142	3	som.ddate	订单日期	>=	2026-6-1	date	\N	0	f	t	2026-06-09 13:16:08.762179+08
143	3	p.cpersonname	客户经理	eq		text	\N	1	f	t	2026-06-09 13:16:08.762179+08
144	3	dc.cdcname	地区	!=	济南市	text	\N	1	f	t	2026-06-09 13:16:08.762179+08
145	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-09 13:16:08.762179+08
247	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-11 14:49:10.427456+08
248	3	p.cpersonname	客户经理	eq		text	\N	1	f	t	2026-06-11 14:49:10.427456+08
249	3	dc.cdcname	地区	!=		text	\N	1	f	t	2026-06-11 14:49:10.427456+08
271	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-12 22:20:38.035467+08
272	3	p.cpersonname	客户经理	eq		select	\N	1	f	t	2026-06-12 22:20:38.035467+08
273	3	dc.cdcname	地区	eq		text	\N	1	f	t	2026-06-12 22:20:38.035467+08
274	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-12 22:20:38.035467+08
146	3	som.ddate	订单日期	>=	2026-5-1	date	\N	0	f	t	2026-06-09 13:16:22.60677+08
147	3	p.cpersonname	客户经理	eq		text	\N	1	f	t	2026-06-09 13:16:22.60677+08
148	3	dc.cdcname	地区	!=	济南市	text	\N	1	f	t	2026-06-09 13:16:22.60677+08
149	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-09 13:16:22.60677+08
150	3	som.ddate	订单日期	>=	2026-5-1	date	\N	0	f	t	2026-06-09 13:17:51.032185+08
151	3	p.cpersonname	客户经理	eq		text	\N	1	f	t	2026-06-09 13:17:51.032185+08
152	3	dc.cdcname	地区	!=	济南市	text	\N	1	f	t	2026-06-09 13:17:51.032185+08
153	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-09 13:17:51.032185+08
160	3	dc.cdcname	地区	!=	济南市	text	\N	1	f	t	2026-06-09 16:30:19.752979+08
161	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-09 16:30:19.752979+08
138	3	som.ddate	订单日期	>=	2016-6-1	date	\N	0	f	t	2026-06-09 13:15:07.955009+08
139	3	p.cpersonname	客户经理	eq		text	\N	1	f	t	2026-06-09 13:15:07.955009+08
290	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-13 09:03:05.107724+08
291	3	p.cpersoncode	客户经理	eq		select	\N	1	f	t	2026-06-13 09:03:05.107724+08
292	3	dc.cdcname	地区	eq		text	\N	1	f	t	2026-06-13 09:03:05.107724+08
293	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-13 09:03:05.107724+08
24	3	cus.cCusAbbName	cus.cCusAbbName	like	金荣信	text	\N	2	f	t	2026-06-05 18:01:12.77891+08
140	3	dc.cdcname	地区	!=	济南市	text	\N	1	f	t	2026-06-09 13:15:07.955009+08
158	3	som.ddate	订单日期	>=	2026-5-1	date	\N	0	f	t	2026-06-09 16:30:19.752979+08
159	3	p.cpersonname	客户经理	eq		text	\N	1	f	t	2026-06-09 16:30:19.752979+08
250	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-11 14:49:10.427456+08
262	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-12 22:17:40.534996+08
263	3	p.cpersonname	客户经理	eq		select	\N	1	f	t	2026-06-12 22:17:40.534996+08
264	3	dc.cdcname	地区	!=		text	\N	1	f	t	2026-06-12 22:17:40.534996+08
265	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-12 22:17:40.534996+08
327	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-13 09:09:48.782771+08
328	3	p.cpersoncode	客户经理	eq		select	\N	1	f	t	2026-06-13 09:09:48.782771+08
329	3	dc.cdcname	地区	eq		text	\N	1	f	t	2026-06-13 09:09:48.782771+08
330	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-13 09:09:48.782771+08
302	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-13 09:05:46.642336+08
303	3	p.cpersoncode	客户经理	eq		select	\N	1	f	t	2026-06-13 09:05:46.642336+08
304	3	dc.cdcname	地区	eq		text	\N	1	f	t	2026-06-13 09:05:46.642336+08
305	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-13 09:05:46.642336+08
331	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-13 09:13:26.690251+08
332	3	p.cpersoncode	客户经理	eq		select	\N	1	f	t	2026-06-13 09:13:26.690251+08
333	3	dc.cdcname	地区	eq		text	\N	1	f	t	2026-06-13 09:13:26.690251+08
334	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-13 09:13:26.690251+08
389	3	som.ddate	订单日期	between		date	\N	0	f	t	2026-06-25 12:55:40.201189+08
390	3	p.cpersoncode	客户经理	eq		select	\N	1	f	t	2026-06-25 12:55:40.201189+08
391	3	dc.cdcname	地区	like		text	\N	1	f	t	2026-06-25 12:55:40.201189+08
392	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	t	2026-06-25 12:55:40.201189+08
418	3	som.ddate	订单日期	between		date	\N	0	f	f	2026-06-27 11:25:37.858224+08
419	3	p.cpersoncode	客户经理	eq		select	\N	1	f	f	2026-06-27 11:25:37.858224+08
420	3	dc.cdcname	地区	like		text	\N	1	f	f	2026-06-27 11:25:37.858224+08
421	3	cus.cCusAbbName	客户简称	like		text	\N	2	f	f	2026-06-27 11:25:37.858224+08
\.


--
-- Data for Name: erp_rpt_permission; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_permission (id, report_id, principal_type, principal_id, access_type, created_at) FROM stdin;
\.


--
-- Data for Name: erp_rpt_pivot_view; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_pivot_view (autoid, report_id, user_id, pivot_name, pivot_params, is_last, created_at, updated_at, is_shared, created_by_name) FROM stdin;
\.


--
-- Data for Name: erp_rpt_pivot_view_share; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_pivot_view_share (autoid, pivot_view_id, target_type, target_id, created_at) FROM stdin;
\.


--
-- Data for Name: erp_rpt_report; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_report (id, name, title, description, category_id, query_type, query_text, query_datasource, is_system, status, is_deleted, created_at, created_by, updated_at, updated_by, default_tab) FROM stdin;
10002	当年发货成本汇总表	当年发货成本汇总表	销售发货成本汇总表。成本取数规则：如果存货核算总帐中结存数量不为0，取当前查询日期前存货核算最后的成本单价；如果结存数量为0，取最后一次入库单上的成本单价。\nselect dl.ddate as '日期',dl.cdlcode as '发货单号',dl.cCusName as '客户名称'\n,wh.cwhcode as '仓库编码',wh.cWhName as '仓库名称',inv.cInvCode as '存货编码',inv.cInvName as '存货名称',inv.cinvstd as '型号'\n,dls.iquantity as '数量',dls.iNum as '件数',(\nselect case when (0<>( SELECT top 1 CASE   WHEN isnull(iNum,0)<>0\nTHEN isnull(iMoney,0)/iNum ELSE 0 END FROM  dbo.IA_Summary\nWHERE cInvCode = dls.cinvcode AND cWhCode = dls.cwhcode order by IA_Summary.iMonth desc))\nthen (SELECT top 1 CASE WHEN isnull(iNum,0)<>0\nTHEN isnull(iMoney,0)/iNum ELSE 0 END  FROM  dbo.IA_Summary\nWHERE  (1 = 1) AND (cInvCode = dls.cinvcode) AND (cWhCode = dls.cwhcode) order by IA_Summary.iMonth desc)\nELSE (select top 1 ISNULL(rds.iUnitCost,0) from rdrecord as rd \nleft join rdrecords as rds on rd.id = rds.id\nwhere brdflag = 1 and rds.cinvcode = dls.cinvcode and rd.cwhcode = dls.cwhcode\norder by rd.ddate desc ) END )AS  '成本单价',(\nselect dls.iQuantity * case when (0<>( SELECT top 1 CASE \nWHEN isnull(iNum,0)<>0 --当结存数量不为0时，计算存货成本\nTHEN isnull(iMoney,0)/iNum ELSE 0 END FROM  dbo.IA_Summary\nWHERE  (1 = 1) AND (cInvCode = dls.cinvcode) AND (cWhCode = dls.cwhcode) order by IA_Summary.iMonth desc))\nthen (SELECT top 1 CASE WHEN isnull(iNum,0)<>0 --当结存数量不为0时，计算存货成本\nTHEN isnull(iMoney,0)/iNum ELSE 0 END FROM  dbo.IA_Summary\nWHERE  (1 = 1) AND (cInvCode = dls.cinvcode) AND (cWhCode = dls.cwhcode) order by IA_Summary.iMonth desc)\nELSE (select top 1 ISNULL(rds.iUnitCost,0) from rdrecord as rd --取存货最后一次入库成本\nleft join rdrecords as rds on rd.id = rds.id where brdflag = 1 and rds.cinvcode = dls.cinvcode and rd.cwhcode = dls.cwhcode\norder by rd.ddate desc ) END )AS  '成本'\nfrom DispatchList as dl\nLEFT JOIN DispatchLists as dls on dl.dlid = dls.DLID\nLEFT JOIN Customer as cus on cus.ccuscode = dl.cCusCode\nLEFT JOIN Inventory as inv on inv.cInvCode = dls.cInvCode\nLEFT JOIN InventoryClass as invcls on inv.cInvCCode = invcls.cInvCCode\nLEFT JOIN DistrictClass as dc on cus.cDCCode = dc.cDCCode\nLEFT JOIN Warehouse as wh on wh.cwhcode = dls.cWhCode\nwhere 1 = 1\nand year(dl.ddate) = year(getdate())	3	sql	select dl.ddate as '日期',dl.cdlcode as '发货单号',dl.cCusName as '客户名称'\n,wh.cwhcode as '仓库编码',wh.cWhName as '仓库名称',inv.cInvCode as '存货编码',inv.cInvName as '存货名称',inv.cinvstd as '型号'\n,dls.iquantity as '数量',dls.iNum as '件数',(\nselect case when (0<>( SELECT top 1 CASE   WHEN isnull(iNum,0)<>0\nTHEN isnull(iMoney,0)/iNum ELSE 0 END FROM  dbo.IA_Summary\nWHERE cInvCode = dls.cinvcode AND cWhCode = dls.cwhcode order by IA_Summary.iMonth desc))\nthen (SELECT top 1 CASE WHEN isnull(iNum,0)<>0\nTHEN isnull(iMoney,0)/iNum ELSE 0 END  FROM  dbo.IA_Summary\nWHERE  (1 = 1) AND (cInvCode = dls.cinvcode) AND (cWhCode = dls.cwhcode) order by IA_Summary.iMonth desc)\nELSE (select top 1 ISNULL(rds.iUnitCost,0) from rdrecord as rd \nleft join rdrecords as rds on rd.id = rds.id\nwhere brdflag = 1 and rds.cinvcode = dls.cinvcode and rd.cwhcode = dls.cwhcode\norder by rd.ddate desc ) END )AS  '成本单价',(\nselect dls.iQuantity * case when (0<>( SELECT top 1 CASE \nWHEN isnull(iNum,0)<>0\nTHEN isnull(iMoney,0)/iNum ELSE 0 END FROM  dbo.IA_Summary\nWHERE  (1 = 1) AND (cInvCode = dls.cinvcode) AND (cWhCode = dls.cwhcode) order by IA_Summary.iMonth desc))\nthen (SELECT top 1 CASE WHEN isnull(iNum,0)<>0\nTHEN isnull(iMoney,0)/iNum ELSE 0 END FROM  dbo.IA_Summary\nWHERE  (1 = 1) AND (cInvCode = dls.cinvcode) AND (cWhCode = dls.cwhcode) order by IA_Summary.iMonth desc)\nELSE (select top 1 ISNULL(rds.iUnitCost,0) from rdrecord as rd\nleft join rdrecords as rds on rd.id = rds.id where brdflag = 1 and rds.cinvcode = dls.cinvcode and rd.cwhcode = dls.cwhcode\norder by rd.ddate desc ) END )AS  '成本'\nfrom DispatchList as dl\nLEFT JOIN DispatchLists as dls on dl.dlid = dls.DLID\nLEFT JOIN Customer as cus on cus.ccuscode = dl.cCusCode\nLEFT JOIN Inventory as inv on inv.cInvCode = dls.cInvCode\nLEFT JOIN InventoryClass as invcls on inv.cInvCCode = invcls.cInvCCode\nLEFT JOIN DistrictClass as dc on cus.cDCCode = dc.cDCCode\nLEFT JOIN Warehouse as wh on wh.cwhcode = dls.cWhCode\nwhere 1 = 1\nand year(dl.ddate) = year(getdate())	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:07:15.306969+08	1	sql
30004	应收余额表	应收余额表	应收余额表_银行	4	proc	dflproc_AR_MX_Accouting_ufida_forBank	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:08:04.412237+08	1	sql
1	销售发货单明细表	发货明细表	销售发货单明细表	1	sql	select dl.ddate,dl.cdlcode,dl.cCusName,dl.dcreatesystime,case when (CHARINDEX('(', cus.cCusAbbName)>0 and  CHARINDEX(')', cus.cCusAbbName)>0 ) \nthen SUBSTRING(cus.cCusAbbName,CHARINDEX('(', cus.cCusAbbName)+1, CHARINDEX(')', cus.cCusAbbName)-1-CHARINDEX('(', cus.cCusAbbName))\nelse cus.cCusAbbName end as 'CusAbbName'\n,cus.ccusperson,wh.cwhcode,wh.cWhName,inv.cInvCode,inv.cInvName,inv.cinvstd,dls.iquantity,dls.iNum,dls.iTaxUnitPrice,dls.iSum,dl.cVerifier,dl.cshipAddress \nfrom DispatchList as dl\nLEFT JOIN DispatchLists as dls on dl.dlid = dls.DLID\nLEFT JOIN Customer as cus on cus.ccuscode = dl.cCusCode\nLEFT JOIN Inventory as inv on inv.cInvCode = dls.cInvCode\nLEFT JOIN InventoryClass as invcls on inv.cInvCCode = invcls.cInvCCode\nLEFT JOIN DistrictClass as dc on cus.cDCCode = dc.cDCCode\nLEFT JOIN WareHouse as wh on wh.cWhCode = dls.cWhCode\nwhere 1 = 1	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 11:06:07.056201+08	3	sql
20002	本地销售平均量	本地销售平均量	本地销售平均量	1	sql	select cast(year(dl.ddate) as nvarchar) + '-' + cast(month(dl.dDate) as nvarchar) as '年月'\n,wh.cwhName,invcls.cInvCName,inv.cInvStd,dls.iquantity\nfrom DispatchList as dl\nLEFT JOIN DispatchLists as dls on dl.dlid = dls.DLID\nLEFT JOIN Customer as cus on cus.ccuscode = dl.cCusCode\nLEFT JOIN Inventory as inv on inv.cInvCode = dls.cInvCode\nLEFT JOIN InventoryClass as invcls on inv.cInvCCode = invcls.cInvCCode\nLEFT JOIN DistrictClass as dc on cus.cDCCode = dc.cDCCode\nLEFT JOIN WareHouse as wh on wh.cWhCode = dls.cWhCode\nwhere 1 = 1	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:06:07.143067+08	1	sql
30003	应收明细帐	应收明细帐	应收明细帐dflproc_\nAR_MX_Accouting @cusCode='0538sysm',@iMonth=11,@cusName=''	4	proc	dflproc_AR_MX_Accouting	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:08:12.826753+08	1	sql
40007	销售订单明细表_含折扣	销售订单明细表_含折扣	销售订单明细表_含折扣0002002	1	proc	dflproc_SOListWithZK 	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:05:27.163472+08	1	sql
40006	存货分布明细表	存货分布明细表	存货分布明细表\nexec dflproc_ST_InventoryDistributionTable_LastCost @sDate,@eDate	3	proc	dflproc_ST_InventoryDistributionTable_LastCost	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:06:57.527175+08	1	sql
40004	存货分布表_最新成本	存货分布表_最新成本	存货分布表_最新成本\nexec dflproc_ST_InventoryDistributionTable_LastCost @sDate,@eDate	3	proc	dflproc_ST_InventoryDistributionTable_LastCost	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:07:08.552179+08	1	sql
40005	存货分布表_计算成本	存货分布表_计算成本	存货分布表_计算成本\nexec dflproc_ST_InventoryDistributionTable_LastCost @sDate,@eDate	3	proc	dflproc_ST_InventoryDistributionTable_LastCost	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:07:21.501422+08	1	sql
30005	总账余额表	总账余额表?	总账余额表1133	4	sql	ufdata_006_2018.dbo.GL_P_FSEYEB_1133_ForBank	erp_u871_currentYear	f	draft	f	2026-06-05 18:01:12.77891+08	1	2026-06-13 09:08:19.973521+08	1	sql
2	销售发货单 列表	销售发货单 跨十年列表	销售发货单 明细表，跨十年列表，可透视	1	sql	SELECT year,month,ddate,cdcname,cpersonname,cpersoncode,cCusName,cCusAbbName,cShipAddress,cCusPerson,cdlcode,cmaker,cWhName,cInvTopClsName,cInvName,cInvCCode,cInvCName,iQuantity,iNum,isum\nfrom dflView_eams_crossYearDispatch\nwhere 1=1 	erp_u871_currentYear	f	published	f	2026-06-05 18:01:12.77891+08	1	2026-06-27 11:24:25.48937+08	1	table
30002	当年发货成本计算定时数据	当年发货成本计算-定时	模拟ERP存货核算记帐过程,计算当前结帐月后的发货成本.\n定时数据，查询快，定时：8，11，14，17，20	3	proc	dflproc_report_accountingCost	erp_u871_currentYear	f	published	f	2026-06-05 18:01:12.77891+08	1	2026-06-27 11:26:09.214036+08	1	pivot
3	销售订单列表	销售订单列表	销售订单 明细表 透视表	1	sql	SELECT year(som.ddate) as '年',month(som.ddate) as '月',dc.cdcname as '地区',p.cpersonname as '客户经理',cus.cCusName as '客户名称'\n,case when (CHARINDEX('(', cus.cCusAbbName)>0 and  CHARINDEX(')', cus.cCusAbbName)>0 ) \n\t\tthen SUBSTRING(cus.cCusAbbName,CHARINDEX('(', cus.cCusAbbName)+1, CHARINDEX(')', cus.cCusAbbName)-1-CHARINDEX('(', cus.cCusAbbName))\n\t\telse cus.cCusAbbName end as '客户简称'\n,cus.cCusPerson as '联系人','' as '仓库',\ninvtopcls.cInvCName as '存货顶级分类',inv.cInvName '存货名称',invcls.cInvCCode as '存货分类编码',invcls.cInvCName as '存货分类',\niQuantity as '数量',isum as '金额'\nfrom SO_SOMain as som LEFT JOIN SO_SODetails as sod on som.id = sod.ID\nLEFT JOIN Inventory as inv on inv.cinvcode = sod.cInvCode \nLEFT JOIN ComputationUnit as cu on inv.cComUnitCode = cu.cComunitCode\nLEFT JOIN Customer as cus on cus.ccuscode = som.cCusCode\nLEFT JOIN Person as p on p.cpersoncode = som.cPersonCode\nLEFT JOIN DistrictClass as dc on dc.cdccode = cus.cdccode\nLEFT JOIN InventoryClass as invcls on invcls.cinvccode = inv.cinvccode\nLEFT JOIN InventoryClass as invtopcls on left(invcls.cInvCCode,2) = invtopcls.cInvCCode\nwhere 1 = 1	erp_u871_currentYear	f	published	f	2026-06-05 18:01:12.77891+08	1	2026-06-27 11:25:37.858224+08	1	table
30006	当年发货成本计算实时数据	当年发货成本计算-实时	模拟ERP存货核算记帐过程,计算当前结帐月后的发货成本.\n实时数据，查询过程慢	3	proc	dflproc_ex_accountingCost\ndflproc_report_accountingCost	erp_u871_currentYear	f	published	f	2026-06-05 18:01:12.77891+08	1	2026-06-30 09:52:14.036273+08	1	pivot
\.


--
-- Data for Name: erp_rpt_sort; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_sort (id, report_id, field_name, direction, sort_order, created_at) FROM stdin;
55	1	cdlcode	asc	0	2026-06-13 11:06:07.056201+08
56	1	wh.cwhname	asc	1	2026-06-13 11:06:07.056201+08
57	1	inv.cinvcode	asc	2	2026-06-13 11:06:07.056201+08
73	2	ddate	DESC	1	2026-06-27 11:24:25.48937+08
74	2	cdcname	ASC	2	2026-06-27 11:24:25.48937+08
\.


--
-- Data for Name: erp_rpt_table_view; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_table_view (autoid, report_id, user_id, view_name, view_params, is_last, is_shared, created_by_name, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: erp_rpt_table_view_share; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_rpt_table_view_share (autoid, view_id, target_type, target_id, created_at) FROM stdin;
\.


--
-- Data for Name: erp_settings_datasource; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_settings_datasource (id, name, display_name, db_type, connection_string, description, sort_order, is_enabled, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
1	main	main DB (PostgreSQL)	postgresql	Host=localhost;Port=5432;Database=eams2026;Username=postgres;Password=postgres	EAMS2026 main database	1	t	f	2026-06-06 09:41:02.347594+08	1	2026-06-06 09:41:02.347594+08	0
2	eams_4.6	eams_4.6 (SQL Server)	sqlserver	Server=db;Database=AppData;User ID=sa;Password=dfl_DB;TrustServerCertificate=True	EAMS 4.6 SQL Server	2	t	f	2026-06-06 09:41:02.347594+08	1	2026-06-14 16:10:15.629383+08	1
4	erp	ERP (U8 SQL Server)	sqlserver	Server=u8srv;User ID=sa;Password=dfl_UF2022;TrustServerCertificate=True	U8 ERP database for vouch modify	3	t	t	2026-06-14 16:02:52.721436+08	1	2026-06-14 16:02:52.721436+08	0
3	erp_u871_currentYear	erp_U8	sqlserver	Server=u8srv;Database=UFDATA_008_2026;User ID=sa;Password=dfl_UF2022;TrustServerCertificate=True;Encrypt=false	erp_u871_currentYear SqlServer2005	0	t	f	2026-06-06 10:05:17.43703+08	1	2026-06-14 18:40:44.923088+08	1
\.


--
-- Data for Name: erp_settings_salesperson_map; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_settings_salesperson_map (employee_id, salesperson_code, salesperson_name, created_at, type) FROM stdin;
\.


--
-- Data for Name: erp_vouch_modify_logs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_vouch_modify_logs (id, vouch_type, vouch_id, vouch_code, field_name, old_value, new_value, operator_id, operator_name, operate_at, status, error_msg) FROM stdin;
\.


--
-- Name: erp_rpt_table_view_autoid_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.erp_rpt_table_view_autoid_seq', 1, false);


--
-- Name: erp_rpt_table_view_share_autoid_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.erp_rpt_table_view_share_autoid_seq', 1, false);


--
-- Name: erp_settings_datasource_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.erp_settings_datasource_id_seq', 5, true);


--
-- Name: erp_vouch_modify_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.erp_vouch_modify_logs_id_seq', 27, true);


--
-- Name: rpt_bookmark_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_bookmark_id_seq', 1, false);


--
-- Name: rpt_category_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_category_id_seq', 15, true);


--
-- Name: rpt_chart_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_chart_id_seq', 237, true);


--
-- Name: rpt_execution_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_execution_log_id_seq', 325, true);


--
-- Name: rpt_field_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_field_id_seq', 2156, true);


--
-- Name: rpt_field_permission_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_field_permission_id_seq', 1, false);


--
-- Name: rpt_filter_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_filter_id_seq', 421, true);


--
-- Name: rpt_permission_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_permission_id_seq', 81, true);


--
-- Name: rpt_pivot_view_autoid_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_pivot_view_autoid_seq', 11, true);


--
-- Name: rpt_pivot_view_share_autoid_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_pivot_view_share_autoid_seq', 15, true);


--
-- Name: rpt_report_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_report_id_seq', 40008, true);


--
-- Name: rpt_sort_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rpt_sort_id_seq', 74, true);


--
-- Name: erp_rpt_bookmark erp_rpt_bookmark_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_bookmark
    ADD CONSTRAINT erp_rpt_bookmark_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_category erp_rpt_category_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_category
    ADD CONSTRAINT erp_rpt_category_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_chart erp_rpt_chart_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_chart
    ADD CONSTRAINT erp_rpt_chart_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_execution_log erp_rpt_execution_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_execution_log
    ADD CONSTRAINT erp_rpt_execution_log_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_field_permission erp_rpt_field_permission_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_field_permission
    ADD CONSTRAINT erp_rpt_field_permission_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_field erp_rpt_field_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_field
    ADD CONSTRAINT erp_rpt_field_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_filter erp_rpt_filter_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_filter
    ADD CONSTRAINT erp_rpt_filter_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_permission erp_rpt_permission_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_permission
    ADD CONSTRAINT erp_rpt_permission_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_pivot_view erp_rpt_pivot_view_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view
    ADD CONSTRAINT erp_rpt_pivot_view_pkey PRIMARY KEY (autoid);


--
-- Name: erp_rpt_pivot_view_share erp_rpt_pivot_view_share_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view_share
    ADD CONSTRAINT erp_rpt_pivot_view_share_pkey PRIMARY KEY (autoid);


--
-- Name: erp_rpt_report erp_rpt_report_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_report
    ADD CONSTRAINT erp_rpt_report_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_sort erp_rpt_sort_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_sort
    ADD CONSTRAINT erp_rpt_sort_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_table_view erp_rpt_table_view_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_table_view
    ADD CONSTRAINT erp_rpt_table_view_pkey PRIMARY KEY (autoid);


--
-- Name: erp_rpt_table_view_share erp_rpt_table_view_share_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_table_view_share
    ADD CONSTRAINT erp_rpt_table_view_share_pkey PRIMARY KEY (autoid);


--
-- Name: erp_rpt_table_view_share erp_rpt_table_view_share_view_id_target_type_target_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_table_view_share
    ADD CONSTRAINT erp_rpt_table_view_share_view_id_target_type_target_id_key UNIQUE (view_id, target_type, target_id);


--
-- Name: erp_settings_datasource erp_settings_datasource_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_settings_datasource
    ADD CONSTRAINT erp_settings_datasource_pkey PRIMARY KEY (id);


--
-- Name: erp_settings_salesperson_map erp_settings_salesperson_map_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_settings_salesperson_map
    ADD CONSTRAINT erp_settings_salesperson_map_pkey PRIMARY KEY (employee_id);


--
-- Name: erp_vouch_modify_logs erp_vouch_modify_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_vouch_modify_logs
    ADD CONSTRAINT erp_vouch_modify_logs_pkey PRIMARY KEY (id);


--
-- Name: erp_rpt_pivot_view_share rpt_pivot_view_share_pivot_view_id_target_type_target_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view_share
    ADD CONSTRAINT rpt_pivot_view_share_pivot_view_id_target_type_target_id_key UNIQUE (pivot_view_id, target_type, target_id);


--
-- Name: idx_erp_rpt_bookmark_uniq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_erp_rpt_bookmark_uniq ON public.erp_rpt_bookmark USING btree (user_id, report_id);


--
-- Name: idx_erp_rpt_bookmark_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_bookmark_user ON public.erp_rpt_bookmark USING btree (user_id);


--
-- Name: idx_erp_rpt_category_parent; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_category_parent ON public.erp_rpt_category USING btree (parent_id) WHERE (is_deleted = false);


--
-- Name: idx_erp_rpt_chart_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_chart_report ON public.erp_rpt_chart USING btree (report_id) WHERE (is_deleted = false);


--
-- Name: idx_erp_rpt_execution_log_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_execution_log_report ON public.erp_rpt_execution_log USING btree (report_id);


--
-- Name: idx_erp_rpt_execution_log_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_execution_log_user ON public.erp_rpt_execution_log USING btree (user_id);


--
-- Name: idx_erp_rpt_field_permission_uniq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_erp_rpt_field_permission_uniq ON public.erp_rpt_field_permission USING btree (report_id, field_name, principal_type, principal_id);


--
-- Name: idx_erp_rpt_field_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_field_report ON public.erp_rpt_field USING btree (report_id) WHERE (is_deleted = false);


--
-- Name: idx_erp_rpt_filter_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_filter_report ON public.erp_rpt_filter USING btree (report_id) WHERE (is_deleted = false);


--
-- Name: idx_erp_rpt_permission_uniq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_erp_rpt_permission_uniq ON public.erp_rpt_permission USING btree (report_id, principal_type, principal_id, access_type);


--
-- Name: idx_erp_rpt_report_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_report_category ON public.erp_rpt_report USING btree (category_id) WHERE (is_deleted = false);


--
-- Name: idx_erp_rpt_report_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_erp_rpt_report_name ON public.erp_rpt_report USING btree (name) WHERE (is_deleted = false);


--
-- Name: idx_erp_rpt_report_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_report_status ON public.erp_rpt_report USING btree (status) WHERE (is_deleted = false);


--
-- Name: idx_erp_rpt_sort_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_rpt_sort_report ON public.erp_rpt_sort USING btree (report_id);


--
-- Name: idx_erp_settings_datasource_enabled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_settings_datasource_enabled ON public.erp_settings_datasource USING btree (is_enabled) WHERE (is_deleted = false);


--
-- Name: idx_erp_settings_datasource_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_erp_settings_datasource_name ON public.erp_settings_datasource USING btree (name) WHERE (is_deleted = false);


--
-- Name: idx_erp_settings_salesperson_map_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_settings_salesperson_map_code ON public.erp_settings_salesperson_map USING btree (salesperson_code);


--
-- Name: idx_erp_vouch_modify_logs_operate_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_vouch_modify_logs_operate_at ON public.erp_vouch_modify_logs USING btree (operate_at DESC);


--
-- Name: idx_erp_vouch_modify_logs_operator_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_vouch_modify_logs_operator_id ON public.erp_vouch_modify_logs USING btree (operator_id);


--
-- Name: idx_erp_vouch_modify_logs_vouch_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_erp_vouch_modify_logs_vouch_type ON public.erp_vouch_modify_logs USING btree (vouch_type);


--
-- Name: idx_pivot_view_report_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pivot_view_report_user ON public.erp_rpt_pivot_view USING btree (report_id, user_id);


--
-- Name: idx_pivot_view_share_target; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pivot_view_share_target ON public.erp_rpt_pivot_view_share USING btree (target_type, target_id);


--
-- Name: idx_rpt_execution_log_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rpt_execution_log_time ON public.erp_rpt_execution_log USING btree (executed_at DESC);


--
-- Name: idx_rpt_table_view_report; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rpt_table_view_report ON public.erp_rpt_table_view USING btree (report_id, user_id);


--
-- Name: idx_rpt_table_view_share_target; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rpt_table_view_share_target ON public.erp_rpt_table_view_share USING btree (target_type, target_id);


--
-- Name: erp_rpt_table_view erp_rpt_table_view_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_table_view
    ADD CONSTRAINT erp_rpt_table_view_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_table_view_share erp_rpt_table_view_share_view_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_table_view_share
    ADD CONSTRAINT erp_rpt_table_view_share_view_id_fkey FOREIGN KEY (view_id) REFERENCES public.erp_rpt_table_view(autoid) ON DELETE CASCADE;


--
-- Name: erp_settings_salesperson_map fk_erp_settings_salesperson_map_employee; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_settings_salesperson_map
    ADD CONSTRAINT fk_erp_settings_salesperson_map_employee FOREIGN KEY (employee_id) REFERENCES public.sys_employees(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_bookmark rpt_bookmark_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_bookmark
    ADD CONSTRAINT rpt_bookmark_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_category rpt_category_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_category
    ADD CONSTRAINT rpt_category_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.erp_rpt_category(id) ON DELETE SET NULL;


--
-- Name: erp_rpt_chart rpt_chart_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_chart
    ADD CONSTRAINT rpt_chart_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_execution_log rpt_execution_log_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_execution_log
    ADD CONSTRAINT rpt_execution_log_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_field_permission rpt_field_permission_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_field_permission
    ADD CONSTRAINT rpt_field_permission_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_field rpt_field_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_field
    ADD CONSTRAINT rpt_field_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_filter rpt_filter_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_filter
    ADD CONSTRAINT rpt_filter_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_permission rpt_permission_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_permission
    ADD CONSTRAINT rpt_permission_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_pivot_view rpt_pivot_view_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view
    ADD CONSTRAINT rpt_pivot_view_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- Name: erp_rpt_pivot_view_share rpt_pivot_view_share_pivot_view_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view_share
    ADD CONSTRAINT rpt_pivot_view_share_pivot_view_id_fkey FOREIGN KEY (pivot_view_id) REFERENCES public.erp_rpt_pivot_view(autoid) ON DELETE CASCADE;


--
-- Name: erp_rpt_report rpt_report_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_report
    ADD CONSTRAINT rpt_report_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.erp_rpt_category(id) ON DELETE SET NULL;


--
-- Name: erp_rpt_sort rpt_sort_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_sort
    ADD CONSTRAINT rpt_sort_report_id_fkey FOREIGN KEY (report_id) REFERENCES public.erp_rpt_report(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict xO0B5IvKzBCbB4gfRv0NLWYw49gKY7azkiWh8JC2QXcw5Tjh3XB8yuzmImVKd7D

