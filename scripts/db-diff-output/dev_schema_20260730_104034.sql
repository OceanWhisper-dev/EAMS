--
-- PostgreSQL database dump
--

\restrict CoAb5Lu2atcZgdVLFCPWCAShWDiL3198GhR4IySd4RFbkT5fRi2UNZc1CdlG5Yw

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

--
-- Name: generate_oa_company_code(text, text, text, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.generate_oa_company_code(p_attender text, p_customer_info text, p_region text DEFAULT ''::text, p_date date DEFAULT CURRENT_DATE) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
    region_code TEXT;
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    -- 根据地区信息判断 J/W，优先使用 p_region
    IF p_region IS NOT NULL AND p_region != '' THEN
        IF p_region LIKE '%济南%' THEN
            region_code := 'J';
        ELSE
            region_code := 'W';
        END IF;
    ELSIF p_customer_info LIKE '%济南%' THEN
        region_code := 'J';
    ELSE
        region_code := 'W';
    END IF;

    today_date := to_char(p_date, 'YYYYMMDD');

    SELECT COALESCE(MAX(CAST(RIGHT(company_code, 2) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE company_code LIKE COALESCE(p_attender, '未知') || region_code || today_date || '%'
      AND is_deleted = FALSE;

    result := COALESCE(p_attender, '未知') || region_code || today_date || LPAD(seq_num::TEXT, 2, '0');
    RETURN result;
END;
$$;


--
-- Name: generate_oa_sign_form_no(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.generate_oa_sign_form_no() RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    today_date := to_char(NOW(), 'YYYYMMDD');
    -- 获取今天已生成的序号最大值
    SELECT COALESCE(MAX(CAST(SUBSTRING(form_no FROM 11 FOR 4) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE form_no LIKE 'QC' || today_date || '%';
    result := 'QC' || today_date || LPAD(seq_num::TEXT, 4, '0');
    RETURN result;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: attendance_day_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_day_types (
    id bigint NOT NULL,
    day_type_name character varying(50) NOT NULL,
    day_type_caption character varying(50),
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_day_types; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_day_types IS '日期类型';


--
-- Name: attendance_day_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_day_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_day_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_day_types_id_seq OWNED BY public.attendance_day_types.id;


--
-- Name: attendance_dingtalk_card_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_dingtalk_card_records (
    id bigint CONSTRAINT dingtalk_card_records_id_not_null NOT NULL,
    user_id character varying(100) CONSTRAINT dingtalk_card_records_user_id_not_null NOT NULL,
    user_name character varying(100),
    work_date date CONSTRAINT dingtalk_card_records_work_date_not_null NOT NULL,
    check_time timestamp without time zone CONSTRAINT dingtalk_card_records_check_time_not_null NOT NULL,
    check_type character varying(20),
    time_result character varying(20),
    base_check_time timestamp without time zone,
    source_type character varying(10) DEFAULT 'dingtalk'::character varying,
    created_at timestamp without time zone DEFAULT now(),
    synced_at timestamp without time zone DEFAULT now(),
    is_deleted boolean DEFAULT false
);


--
-- Name: TABLE attendance_dingtalk_card_records; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_dingtalk_card_records IS '钉钉打卡记录缓存表（由 Migration 036 重命名自 dingtalk_card_records）';


--
-- Name: COLUMN attendance_dingtalk_card_records.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.user_id IS '钉钉用户ID';


--
-- Name: COLUMN attendance_dingtalk_card_records.user_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.user_name IS '用户姓名';


--
-- Name: COLUMN attendance_dingtalk_card_records.work_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.work_date IS '考勤日期';


--
-- Name: COLUMN attendance_dingtalk_card_records.check_time; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.check_time IS '实际打卡时间';


--
-- Name: COLUMN attendance_dingtalk_card_records.check_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.check_type IS '打卡类型: OnDuty=上班 OffDuty=下班';


--
-- Name: COLUMN attendance_dingtalk_card_records.time_result; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.time_result IS '打卡结果: Normal=正常 Early=早退 Late=迟到 NotSigned=未打卡';


--
-- Name: COLUMN attendance_dingtalk_card_records.base_check_time; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.base_check_time IS '基线打卡时间(应打卡时间)';


--
-- Name: COLUMN attendance_dingtalk_card_records.source_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_card_records.source_type IS '数据来源';


--
-- Name: attendance_dingtalk_employees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_dingtalk_employees (
    id bigint CONSTRAINT dingtalk_employees_id_not_null NOT NULL,
    user_id character varying(100) CONSTRAINT dingtalk_employees_user_id_not_null NOT NULL,
    user_name character varying(100) CONSTRAINT dingtalk_employees_user_name_not_null NOT NULL,
    department_id bigint,
    department_name character varying(200),
    status integer DEFAULT 1,
    created_at timestamp without time zone DEFAULT now(),
    synced_at timestamp without time zone DEFAULT now(),
    is_deleted boolean DEFAULT false,
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_dingtalk_employees; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_dingtalk_employees IS '钉钉考勤员工缓存表（由 Migration 036 重命名自 dingtalk_employees）';


--
-- Name: COLUMN attendance_dingtalk_employees.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_employees.user_id IS '钉钉用户ID';


--
-- Name: COLUMN attendance_dingtalk_employees.user_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_employees.user_name IS '用户姓名';


--
-- Name: COLUMN attendance_dingtalk_employees.department_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_employees.department_id IS '钉钉部门ID';


--
-- Name: COLUMN attendance_dingtalk_employees.department_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_employees.department_name IS '部门名称';


--
-- Name: COLUMN attendance_dingtalk_employees.status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_employees.status IS '状态 1=在职 0=离职';


--
-- Name: COLUMN attendance_dingtalk_employees.synced_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_dingtalk_employees.synced_at IS '最后同步时间';


--
-- Name: attendance_employee_ref_scheme_classes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_employee_ref_scheme_classes (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    class_id bigint NOT NULL,
    period_no integer,
    eff_date date NOT NULL,
    exp_date date,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_employee_ref_scheme_classes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_employee_ref_scheme_classes IS '员工对应班次';


--
-- Name: attendance_employee_ref_scheme_classes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_employee_ref_scheme_classes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_employee_ref_scheme_classes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_employee_ref_scheme_classes_id_seq OWNED BY public.attendance_employee_ref_scheme_classes.id;


--
-- Name: attendance_employees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_employees (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    employee_name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint,
    source character varying(20) DEFAULT 'hwatt'::character varying,
    hwatt_employee_id bigint,
    system_employee_id bigint
);


--
-- Name: TABLE attendance_employees; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_employees IS '考勤员工';


--
-- Name: COLUMN attendance_employees.source; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_employees.source IS '数据来源: hwatt=考勤机, dingtalk=钉钉';


--
-- Name: COLUMN attendance_employees.hwatt_employee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_employees.hwatt_employee_id IS 'HWATT系统员工ID(仅source=hwatt时有值)';


--
-- Name: COLUMN attendance_employees.system_employee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_employees.system_employee_id IS '关联系统员工表(employees.id)，NULL表示未匹配';


--
-- Name: attendance_employees_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_employees_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_employees_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_employees_id_seq OWNED BY public.attendance_employees.id;


--
-- Name: attendance_event_declareds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_event_declareds (
    id bigint NOT NULL,
    event_description character varying(500),
    fee numeric(10,2),
    memo character varying(500),
    check_man character varying(50),
    manager character varying(50),
    record_id bigint NOT NULL,
    is_begin_time boolean DEFAULT false,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_event_declareds; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_event_declareds IS '考勤事由';


--
-- Name: attendance_event_declareds_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_event_declareds_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_event_declareds_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_event_declareds_id_seq OWNED BY public.attendance_event_declareds.id;


--
-- Name: attendance_fee_calculators; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_fee_calculators (
    id bigint NOT NULL,
    day_type_id bigint NOT NULL,
    range_a integer NOT NULL,
    range_b integer NOT NULL,
    range_price numeric(10,2) NOT NULL,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_fee_calculators; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_fee_calculators IS '费用标准';


--
-- Name: attendance_fee_calculators_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_fee_calculators_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_fee_calculators_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_fee_calculators_id_seq OWNED BY public.attendance_fee_calculators.id;


--
-- Name: attendance_holidays; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_holidays (
    id bigint NOT NULL,
    i_year integer NOT NULL,
    s_date date NOT NULL,
    s_name character varying(100),
    b_time time without time zone,
    e_time time without time zone,
    s_description character varying(500),
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_holidays; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_holidays IS '节假日';


--
-- Name: attendance_holidays_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_holidays_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_holidays_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_holidays_id_seq OWNED BY public.attendance_holidays.id;


--
-- Name: attendance_hwatt_card_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_hwatt_card_records (
    id bigint CONSTRAINT hwatt_card_records_id_not_null NOT NULL,
    employee_id bigint CONSTRAINT hwatt_card_records_employee_id_not_null NOT NULL,
    card_time timestamp without time zone CONSTRAINT hwatt_card_records_card_time_not_null NOT NULL,
    card_date date GENERATED ALWAYS AS ((card_time)::date) STORED,
    card_begin time without time zone,
    card_end time without time zone,
    created_at timestamp without time zone DEFAULT now(),
    synced_at timestamp without time zone DEFAULT now(),
    is_deleted boolean DEFAULT false,
    card_type_id integer,
    dev_id bigint
);


--
-- Name: TABLE attendance_hwatt_card_records; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_hwatt_card_records IS 'HWATT打卡记录缓存表（由 Migration 036 重命名自 hwatt_card_records）';


--
-- Name: COLUMN attendance_hwatt_card_records.employee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_card_records.employee_id IS 'HWATT系统员工ID';


--
-- Name: COLUMN attendance_hwatt_card_records.card_time; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_card_records.card_time IS '打卡时间';


--
-- Name: COLUMN attendance_hwatt_card_records.card_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_card_records.card_date IS '打卡日期(计算列)';


--
-- Name: COLUMN attendance_hwatt_card_records.card_begin; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_card_records.card_begin IS '上班打卡时间';


--
-- Name: COLUMN attendance_hwatt_card_records.card_end; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_card_records.card_end IS '下班打卡时间';


--
-- Name: attendance_hwatt_employees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_hwatt_employees (
    id bigint CONSTRAINT hwatt_employees_id_not_null NOT NULL,
    employee_id bigint CONSTRAINT hwatt_employees_employee_id_not_null NOT NULL,
    employee_name character varying(100) CONSTRAINT hwatt_employees_employee_name_not_null NOT NULL,
    status integer DEFAULT 1,
    created_at timestamp without time zone DEFAULT now(),
    synced_at timestamp without time zone DEFAULT now(),
    is_deleted boolean DEFAULT false,
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_hwatt_employees; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_hwatt_employees IS 'HWATT考勤员工缓存表（由 Migration 036 重命名自 hwatt_employees）';


--
-- Name: COLUMN attendance_hwatt_employees.employee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_employees.employee_id IS 'HWATT系统员工ID';


--
-- Name: COLUMN attendance_hwatt_employees.employee_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_employees.employee_name IS '员工姓名';


--
-- Name: COLUMN attendance_hwatt_employees.status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_employees.status IS '状态 1=在职 0=离职';


--
-- Name: COLUMN attendance_hwatt_employees.synced_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_hwatt_employees.synced_at IS '最后同步时间';


--
-- Name: attendance_plan_ref_classes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_plan_ref_classes (
    id bigint NOT NULL,
    class_id bigint NOT NULL,
    plan_id bigint NOT NULL,
    period_no integer,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_plan_ref_classes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_plan_ref_classes IS '计划班次';


--
-- Name: attendance_plan_ref_classes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_plan_ref_classes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_plan_ref_classes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_plan_ref_classes_id_seq OWNED BY public.attendance_plan_ref_classes.id;


--
-- Name: attendance_plan_times; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_plan_times (
    id bigint NOT NULL,
    plan_name character varying(100) NOT NULL,
    day_type_id bigint NOT NULL,
    description character varying(500),
    b_time time without time zone NOT NULL,
    e_time time without time zone NOT NULL,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_plan_times; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_plan_times IS '计划时间';


--
-- Name: attendance_plan_times_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_plan_times_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_plan_times_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_plan_times_id_seq OWNED BY public.attendance_plan_times.id;


--
-- Name: attendance_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_records (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    period_no integer DEFAULT 0,
    s_date date NOT NULL,
    b_att_time time without time zone,
    e_att_time time without time zone,
    b_offset integer,
    e_offset integer,
    b_offset_fee numeric(10,2),
    e_offset_fee numeric(10,2),
    b_time time without time zone,
    e_time time without time zone,
    day_type_id bigint,
    plan_id bigint,
    class_id bigint,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint,
    fee numeric(10,2)
);


--
-- Name: TABLE attendance_records; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_records IS '考勤记录';


--
-- Name: COLUMN attendance_records.fee; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.attendance_records.fee IS '考勤事件费用合计';


--
-- Name: attendance_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_records_id_seq OWNED BY public.attendance_records.id;


--
-- Name: attendance_scheme_classes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance_scheme_classes (
    id bigint NOT NULL,
    class_name character varying(100) NOT NULL,
    periods integer,
    class_description character varying(500),
    class_periods integer,
    is_deleted boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    created_by bigint,
    updated_at timestamp without time zone DEFAULT now(),
    updated_by bigint
);


--
-- Name: TABLE attendance_scheme_classes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.attendance_scheme_classes IS '班次';


--
-- Name: attendance_scheme_classes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attendance_scheme_classes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attendance_scheme_classes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attendance_scheme_classes_id_seq OWNED BY public.attendance_scheme_classes.id;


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
-- Name: dingtalk_card_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dingtalk_card_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dingtalk_card_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dingtalk_card_records_id_seq OWNED BY public.attendance_dingtalk_card_records.id;


--
-- Name: dingtalk_employees_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dingtalk_employees_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dingtalk_employees_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dingtalk_employees_id_seq OWNED BY public.attendance_dingtalk_employees.id;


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
-- Name: hwatt_card_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.hwatt_card_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: hwatt_card_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.hwatt_card_records_id_seq OWNED BY public.attendance_hwatt_card_records.id;


--
-- Name: hwatt_employees_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.hwatt_employees_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: hwatt_employees_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.hwatt_employees_id_seq OWNED BY public.attendance_hwatt_employees.id;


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
-- Name: oa_print_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_print_log (
    id bigint NOT NULL,
    sign_form_id bigint NOT NULL,
    print_template_id bigint NOT NULL,
    printed_by bigint NOT NULL,
    printed_by_name character varying(100) DEFAULT ''::character varying NOT NULL,
    printed_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE oa_print_log; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_print_log IS '签呈打印日志';


--
-- Name: oa_print_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_print_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_print_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_print_log_id_seq OWNED BY public.oa_print_log.id;


--
-- Name: oa_print_template; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_print_template (
    id bigint NOT NULL,
    template_code character varying(50) NOT NULL,
    template_name character varying(200) NOT NULL,
    sign_form_type_code character varying(50) NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    content_html text DEFAULT ''::text NOT NULL,
    is_enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE oa_print_template; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_print_template IS '签呈打印模板';


--
-- Name: COLUMN oa_print_template.sign_form_type_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_print_template.sign_form_type_code IS '关联签呈类型';


--
-- Name: COLUMN oa_print_template.is_default; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_print_template.is_default IS '是否为默认模板';


--
-- Name: COLUMN oa_print_template.content_html; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_print_template.content_html IS '打印HTML模板（{{变量}}占位符）';


--
-- Name: oa_print_template_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_print_template_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_print_template_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_print_template_id_seq OWNED BY public.oa_print_template.id;


--
-- Name: oa_sign_form; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_sign_form (
    id bigint NOT NULL,
    form_no character varying(30) NOT NULL,
    template_code character varying(50) CONSTRAINT oa_sign_form_template_type_code_not_null1 NOT NULL,
    title character varying(500) DEFAULT ''::character varying NOT NULL,
    content_data jsonb DEFAULT '{}'::jsonb NOT NULL,
    proposer_id bigint NOT NULL,
    proposer_name character varying(100) NOT NULL,
    company_code character varying(50) DEFAULT ''::character varying NOT NULL,
    receiver character varying(100) DEFAULT ''::character varying NOT NULL,
    attender character varying(100) DEFAULT ''::character varying NOT NULL,
    cc_list character varying(200) DEFAULT ''::character varying NOT NULL,
    brand_continuation jsonb,
    price_continuation jsonb,
    limit_order_no character varying(100) DEFAULT ''::character varying NOT NULL,
    shipping_address text DEFAULT ''::text NOT NULL,
    freight_payer character varying(50) DEFAULT ''::character varying NOT NULL,
    status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    approved_by character varying(100) DEFAULT ''::character varying NOT NULL,
    approved_at timestamp with time zone,
    created_by bigint NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_by bigint NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    customer_info character varying(200) DEFAULT ''::character varying NOT NULL,
    form_date date,
    CONSTRAINT oa_sign_form_status_check CHECK (((status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


--
-- Name: TABLE oa_sign_form; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_sign_form IS '签呈主表';


--
-- Name: COLUMN oa_sign_form.form_no; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.form_no IS '单号 QC{yyyyMMdd}{4位序列}';


--
-- Name: COLUMN oa_sign_form.template_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.template_code IS '关联模板类型编码';


--
-- Name: COLUMN oa_sign_form.title; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.title IS '事由: "关于 xx公司 政策申请"';


--
-- Name: COLUMN oa_sign_form.content_data; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.content_data IS '提案内容数据(按模板字段结构存储的键值对)';


--
-- Name: COLUMN oa_sign_form.proposer_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.proposer_id IS '提案人ID';


--
-- Name: COLUMN oa_sign_form.proposer_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.proposer_name IS '提案人姓名';


--
-- Name: COLUMN oa_sign_form.company_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.company_code IS '提案公司编码';


--
-- Name: COLUMN oa_sign_form.receiver; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.receiver IS 'TO (接收人/领导)';


--
-- Name: COLUMN oa_sign_form.attender; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.attender IS 'ATT (经办公司/部门)';


--
-- Name: COLUMN oa_sign_form.cc_list; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.cc_list IS 'CC (抄送)';


--
-- Name: COLUMN oa_sign_form.brand_continuation; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.brand_continuation IS '品牌延续: {isContinued, lastPurchaseDate, difference}';


--
-- Name: COLUMN oa_sign_form.price_continuation; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.price_continuation IS '价格延续: {isContinued, lastPurchaseDate, difference}';


--
-- Name: COLUMN oa_sign_form.limit_order_no; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.limit_order_no IS '限单号';


--
-- Name: COLUMN oa_sign_form.shipping_address; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.shipping_address IS '发货地址';


--
-- Name: COLUMN oa_sign_form.freight_payer; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.freight_payer IS '运费方';


--
-- Name: COLUMN oa_sign_form.status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.status IS '状态: Draft→Pending→Approved/Rejected';


--
-- Name: COLUMN oa_sign_form.customer_info; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.customer_info IS '客户信息（用于J/W地区判断）';


--
-- Name: COLUMN oa_sign_form.form_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form.form_date IS '业务日期（取自content_data->>date）';


--
-- Name: oa_sign_form_attachment; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_sign_form_attachment (
    id bigint NOT NULL,
    sign_form_id bigint NOT NULL,
    file_name character varying(200) NOT NULL,
    file_type character varying(100) DEFAULT ''::character varying NOT NULL,
    file_size integer DEFAULT 0 NOT NULL,
    file_data bytea NOT NULL,
    uploaded_by bigint DEFAULT 0 NOT NULL,
    uploaded_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE oa_sign_form_attachment; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_sign_form_attachment IS '签呈审批附件表';


--
-- Name: COLUMN oa_sign_form_attachment.sign_form_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_attachment.sign_form_id IS '签呈ID';


--
-- Name: COLUMN oa_sign_form_attachment.file_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_attachment.file_name IS '原始文件名';


--
-- Name: COLUMN oa_sign_form_attachment.file_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_attachment.file_type IS 'MIME类型';


--
-- Name: COLUMN oa_sign_form_attachment.file_size; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_attachment.file_size IS '文件大小(字节)';


--
-- Name: COLUMN oa_sign_form_attachment.file_data; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_attachment.file_data IS '文件二进制数据';


--
-- Name: COLUMN oa_sign_form_attachment.uploaded_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_attachment.uploaded_by IS '上传人ID';


--
-- Name: oa_sign_form_attachment_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_sign_form_attachment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_sign_form_attachment_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_sign_form_attachment_id_seq OWNED BY public.oa_sign_form_attachment.id;


--
-- Name: oa_sign_form_contact_mapping; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_sign_form_contact_mapping (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    contact_type character varying(30) NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    display_name character varying(100) DEFAULT ''::character varying NOT NULL,
    department character varying(100) DEFAULT ''::character varying NOT NULL,
    CONSTRAINT oa_sign_form_contact_mapping_contact_type_check CHECK (((contact_type)::text = ANY ((ARRAY['receiver'::character varying, 'attender'::character varying, 'cc'::character varying])::text[])))
);


--
-- Name: TABLE oa_sign_form_contact_mapping; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_sign_form_contact_mapping IS '签呈联系人映射（员工→TO/ATT/CC）';


--
-- Name: COLUMN oa_sign_form_contact_mapping.employee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_contact_mapping.employee_id IS '员工ID（关联 Employees 表）';


--
-- Name: COLUMN oa_sign_form_contact_mapping.contact_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_contact_mapping.contact_type IS '联系人类型: receiver=TO, attender=ATT, cc=CC';


--
-- Name: oa_sign_form_contact_mapping_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_sign_form_contact_mapping_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_sign_form_contact_mapping_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_sign_form_contact_mapping_id_seq OWNED BY public.oa_sign_form_contact_mapping.id;


--
-- Name: oa_sign_form_erp_link; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_sign_form_erp_link (
    id bigint NOT NULL,
    sign_form_id bigint NOT NULL,
    link_type character varying(30) NOT NULL,
    erp_table character varying(100) DEFAULT ''::character varying NOT NULL,
    erp_field character varying(100) DEFAULT ''::character varying NOT NULL,
    erp_key character varying(50) DEFAULT ''::character varying NOT NULL,
    erp_code character varying(100) DEFAULT ''::character varying NOT NULL,
    action character varying(20) DEFAULT 'readwrite'::character varying NOT NULL,
    sync_status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    sync_result jsonb,
    sync_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT oa_sign_form_erp_link_action_check CHECK (((action)::text = ANY ((ARRAY['read'::character varying, 'write'::character varying, 'readwrite'::character varying])::text[]))),
    CONSTRAINT oa_sign_form_erp_link_link_type_check CHECK (((link_type)::text = ANY ((ARRAY['order'::character varying, 'dispatch'::character varying, 'product'::character varying, 'customer'::character varying, 'invoice'::character varying])::text[]))),
    CONSTRAINT oa_sign_form_erp_link_sync_status_check CHECK (((sync_status)::text = ANY ((ARRAY['pending'::character varying, 'synced'::character varying, 'failed'::character varying])::text[])))
);


--
-- Name: TABLE oa_sign_form_erp_link; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_sign_form_erp_link IS '签呈ERP关联表';


--
-- Name: COLUMN oa_sign_form_erp_link.link_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_erp_link.link_type IS '关联类型: order/dispatch/product/customer/invoice';


--
-- Name: COLUMN oa_sign_form_erp_link.erp_table; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_erp_link.erp_table IS 'U8表名(SO_SOMain/Dispatch/...)';


--
-- Name: COLUMN oa_sign_form_erp_link.erp_field; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_erp_link.erp_field IS '字段名';


--
-- Name: COLUMN oa_sign_form_erp_link.erp_key; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_erp_link.erp_key IS '主键值(soid/dlid)';


--
-- Name: COLUMN oa_sign_form_erp_link.erp_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_erp_link.erp_code IS '单据编号';


--
-- Name: COLUMN oa_sign_form_erp_link.action; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_erp_link.action IS '操作: read/write/readwrite';


--
-- Name: COLUMN oa_sign_form_erp_link.sync_status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_erp_link.sync_status IS '同步状态: pending/synced/failed';


--
-- Name: oa_sign_form_erp_link_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_sign_form_erp_link_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_sign_form_erp_link_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_sign_form_erp_link_id_seq OWNED BY public.oa_sign_form_erp_link.id;


--
-- Name: oa_sign_form_flow; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_sign_form_flow (
    id bigint NOT NULL,
    sign_form_id bigint NOT NULL,
    user_id bigint NOT NULL,
    user_name character varying(100) NOT NULL,
    role_type character varying(20) NOT NULL,
    action character varying(20) NOT NULL,
    comment text DEFAULT ''::text NOT NULL,
    operated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT oa_sign_form_flow_action_check CHECK (((action)::text = ANY ((ARRAY['submit'::character varying, 'approve'::character varying, 'reject'::character varying, 'withdraw'::character varying, 'manual_approve'::character varying])::text[]))),
    CONSTRAINT oa_sign_form_flow_role_type_check CHECK (((role_type)::text = ANY ((ARRAY['proposer'::character varying, 'creator'::character varying, 'reviewer'::character varying, 'approver'::character varying])::text[])))
);


--
-- Name: TABLE oa_sign_form_flow; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_sign_form_flow IS '签呈审批流记录表';


--
-- Name: COLUMN oa_sign_form_flow.role_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_flow.role_type IS '角色: proposer/creator/reviewer/approver';


--
-- Name: COLUMN oa_sign_form_flow.action; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_flow.action IS '操作: submit/approve/reject/withdraw/manual_approve(纸质录入)';


--
-- Name: COLUMN oa_sign_form_flow.comment; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_flow.comment IS '审批意见/备注';


--
-- Name: oa_sign_form_flow_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_sign_form_flow_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_sign_form_flow_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_sign_form_flow_id_seq OWNED BY public.oa_sign_form_flow.id;


--
-- Name: oa_sign_form_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_sign_form_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_sign_form_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_sign_form_id_seq OWNED BY public.oa_sign_form.id;


--
-- Name: oa_sign_form_template; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oa_sign_form_template (
    id bigint NOT NULL,
    template_code character varying(50) CONSTRAINT oa_sign_form_template_type_code_not_null NOT NULL,
    template_name character varying(100) CONSTRAINT oa_sign_form_template_type_name_not_null NOT NULL,
    category character varying(50) DEFAULT 'other'::character varying NOT NULL,
    fields_config jsonb DEFAULT '{}'::jsonb NOT NULL,
    layout_config jsonb DEFAULT '{}'::jsonb NOT NULL,
    erp_read_config jsonb,
    erp_write_config jsonb,
    is_system boolean DEFAULT false NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    is_enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    layout_html text,
    layout_css text
);


--
-- Name: TABLE oa_sign_form_template; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oa_sign_form_template IS '签呈模板表';


--
-- Name: COLUMN oa_sign_form_template.template_code; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.template_code IS '类型编码: invoice/order/rebate/engineering/below_policy/cross_month/stock_prep';


--
-- Name: COLUMN oa_sign_form_template.template_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.template_name IS '中文名: 开票申请/订购申请/返款申请/工程品订购/低于政策价申请/跨月配购/备货申请';


--
-- Name: COLUMN oa_sign_form_template.category; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.category IS '分类: price/purchase/finance/logistics/other';


--
-- Name: COLUMN oa_sign_form_template.fields_config; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.fields_config IS '字段配置JSON: 定义动态表单的字段结构';


--
-- Name: COLUMN oa_sign_form_template.layout_config; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.layout_config IS '布局配置JSON: 分栏/分组/样式';


--
-- Name: COLUMN oa_sign_form_template.erp_read_config; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.erp_read_config IS 'ERP读映射: 字段→ERP查询SQL';


--
-- Name: COLUMN oa_sign_form_template.erp_write_config; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.erp_write_config IS 'ERP写映射: 审批通过后→ERP回写';


--
-- Name: COLUMN oa_sign_form_template.is_system; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.is_system IS '系统预置模板(不可删除)';


--
-- Name: COLUMN oa_sign_form_template.version; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.oa_sign_form_template.version IS '版本号，每次更新+1';


--
-- Name: oa_sign_form_template_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oa_sign_form_template_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oa_sign_form_template_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oa_sign_form_template_id_seq OWNED BY public.oa_sign_form_template.id;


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
-- Name: v_attendance_report; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_attendance_report AS
 SELECT r.id AS record_id,
    r.employee_id,
    ae.employee_name,
    r.s_date,
    pt.description,
    r.b_att_time,
    r.b_offset,
    r.e_att_time,
    r.e_offset,
    r.b_offset_fee,
    r.e_offset_fee,
    ( SELECT string_agg((
                CASE
                    WHEN ed.is_begin_time THEN '早:'::text
                    ELSE '晚:'::text
                END || (ed.event_description)::text), ';'::text ORDER BY ed.is_begin_time) AS string_agg
           FROM public.attendance_event_declareds ed
          WHERE ((ed.record_id = r.id) AND (ed.is_deleted = false))) AS event,
    ( SELECT max(ed.fee) AS max
           FROM public.attendance_event_declareds ed
          WHERE ((ed.record_id = r.id) AND (ed.fee > (0)::numeric) AND (ed.is_deleted = false))) AS fee
   FROM ((public.attendance_records r
     LEFT JOIN public.attendance_plan_times pt ON ((r.plan_id = pt.id)))
     LEFT JOIN public.attendance_employees ae ON ((r.employee_id = ae.employee_id)))
  WHERE (r.is_deleted = false);


--
-- Name: attendance_day_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_day_types ALTER COLUMN id SET DEFAULT nextval('public.attendance_day_types_id_seq'::regclass);


--
-- Name: attendance_dingtalk_card_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_dingtalk_card_records ALTER COLUMN id SET DEFAULT nextval('public.dingtalk_card_records_id_seq'::regclass);


--
-- Name: attendance_dingtalk_employees id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_dingtalk_employees ALTER COLUMN id SET DEFAULT nextval('public.dingtalk_employees_id_seq'::regclass);


--
-- Name: attendance_employee_ref_scheme_classes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_employee_ref_scheme_classes ALTER COLUMN id SET DEFAULT nextval('public.attendance_employee_ref_scheme_classes_id_seq'::regclass);


--
-- Name: attendance_employees id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_employees ALTER COLUMN id SET DEFAULT nextval('public.attendance_employees_id_seq'::regclass);


--
-- Name: attendance_event_declareds id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_event_declareds ALTER COLUMN id SET DEFAULT nextval('public.attendance_event_declareds_id_seq'::regclass);


--
-- Name: attendance_fee_calculators id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_fee_calculators ALTER COLUMN id SET DEFAULT nextval('public.attendance_fee_calculators_id_seq'::regclass);


--
-- Name: attendance_holidays id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_holidays ALTER COLUMN id SET DEFAULT nextval('public.attendance_holidays_id_seq'::regclass);


--
-- Name: attendance_hwatt_card_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_hwatt_card_records ALTER COLUMN id SET DEFAULT nextval('public.hwatt_card_records_id_seq'::regclass);


--
-- Name: attendance_hwatt_employees id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_hwatt_employees ALTER COLUMN id SET DEFAULT nextval('public.hwatt_employees_id_seq'::regclass);


--
-- Name: attendance_plan_ref_classes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_plan_ref_classes ALTER COLUMN id SET DEFAULT nextval('public.attendance_plan_ref_classes_id_seq'::regclass);


--
-- Name: attendance_plan_times id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_plan_times ALTER COLUMN id SET DEFAULT nextval('public.attendance_plan_times_id_seq'::regclass);


--
-- Name: attendance_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_records ALTER COLUMN id SET DEFAULT nextval('public.attendance_records_id_seq'::regclass);


--
-- Name: attendance_scheme_classes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_scheme_classes ALTER COLUMN id SET DEFAULT nextval('public.attendance_scheme_classes_id_seq'::regclass);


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
-- Name: oa_print_log id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_log ALTER COLUMN id SET DEFAULT nextval('public.oa_print_log_id_seq'::regclass);


--
-- Name: oa_print_template id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_template ALTER COLUMN id SET DEFAULT nextval('public.oa_print_template_id_seq'::regclass);


--
-- Name: oa_sign_form id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form ALTER COLUMN id SET DEFAULT nextval('public.oa_sign_form_id_seq'::regclass);


--
-- Name: oa_sign_form_attachment id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_attachment ALTER COLUMN id SET DEFAULT nextval('public.oa_sign_form_attachment_id_seq'::regclass);


--
-- Name: oa_sign_form_contact_mapping id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_contact_mapping ALTER COLUMN id SET DEFAULT nextval('public.oa_sign_form_contact_mapping_id_seq'::regclass);


--
-- Name: oa_sign_form_erp_link id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_erp_link ALTER COLUMN id SET DEFAULT nextval('public.oa_sign_form_erp_link_id_seq'::regclass);


--
-- Name: oa_sign_form_flow id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_flow ALTER COLUMN id SET DEFAULT nextval('public.oa_sign_form_flow_id_seq'::regclass);


--
-- Name: oa_sign_form_template id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_template ALTER COLUMN id SET DEFAULT nextval('public.oa_sign_form_template_id_seq'::regclass);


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
-- Name: attendance_day_types attendance_day_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_day_types
    ADD CONSTRAINT attendance_day_types_pkey PRIMARY KEY (id);


--
-- Name: attendance_dingtalk_card_records attendance_dingtalk_card_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_dingtalk_card_records
    ADD CONSTRAINT attendance_dingtalk_card_records_pkey PRIMARY KEY (id);


--
-- Name: attendance_dingtalk_employees attendance_dingtalk_employees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_dingtalk_employees
    ADD CONSTRAINT attendance_dingtalk_employees_pkey PRIMARY KEY (id);


--
-- Name: attendance_employee_ref_scheme_classes attendance_employee_ref_scheme_classes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_employee_ref_scheme_classes
    ADD CONSTRAINT attendance_employee_ref_scheme_classes_pkey PRIMARY KEY (id);


--
-- Name: attendance_employees attendance_employees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_employees
    ADD CONSTRAINT attendance_employees_pkey PRIMARY KEY (id);


--
-- Name: attendance_event_declareds attendance_event_declareds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_event_declareds
    ADD CONSTRAINT attendance_event_declareds_pkey PRIMARY KEY (id);


--
-- Name: attendance_fee_calculators attendance_fee_calculators_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_fee_calculators
    ADD CONSTRAINT attendance_fee_calculators_pkey PRIMARY KEY (id);


--
-- Name: attendance_holidays attendance_holidays_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_holidays
    ADD CONSTRAINT attendance_holidays_pkey PRIMARY KEY (id);


--
-- Name: attendance_hwatt_card_records attendance_hwatt_card_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_hwatt_card_records
    ADD CONSTRAINT attendance_hwatt_card_records_pkey PRIMARY KEY (id);


--
-- Name: attendance_hwatt_employees attendance_hwatt_employees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_hwatt_employees
    ADD CONSTRAINT attendance_hwatt_employees_pkey PRIMARY KEY (id);


--
-- Name: attendance_plan_ref_classes attendance_plan_ref_classes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_plan_ref_classes
    ADD CONSTRAINT attendance_plan_ref_classes_pkey PRIMARY KEY (id);


--
-- Name: attendance_plan_times attendance_plan_times_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_plan_times
    ADD CONSTRAINT attendance_plan_times_pkey PRIMARY KEY (id);


--
-- Name: attendance_records attendance_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_records
    ADD CONSTRAINT attendance_records_pkey PRIMARY KEY (id);


--
-- Name: attendance_scheme_classes attendance_scheme_classes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_scheme_classes
    ADD CONSTRAINT attendance_scheme_classes_pkey PRIMARY KEY (id);


--
-- Name: sys_dashboard_widgets dashboard_widgets_widget_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_dashboard_widgets
    ADD CONSTRAINT dashboard_widgets_widget_key_key UNIQUE (widget_key);


--
-- Name: attendance_dingtalk_employees dingtalk_employees_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_dingtalk_employees
    ADD CONSTRAINT dingtalk_employees_user_id_key UNIQUE (user_id);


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
-- Name: attendance_hwatt_employees hwatt_employees_employee_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_hwatt_employees
    ADD CONSTRAINT hwatt_employees_employee_id_key UNIQUE (employee_id);


--
-- Name: oa_print_log oa_print_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_log
    ADD CONSTRAINT oa_print_log_pkey PRIMARY KEY (id);


--
-- Name: oa_print_template oa_print_template_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_template
    ADD CONSTRAINT oa_print_template_pkey PRIMARY KEY (id);


--
-- Name: oa_print_template oa_print_template_template_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_template
    ADD CONSTRAINT oa_print_template_template_code_key UNIQUE (template_code);


--
-- Name: oa_sign_form_attachment oa_sign_form_attachment_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_attachment
    ADD CONSTRAINT oa_sign_form_attachment_pkey PRIMARY KEY (id);


--
-- Name: oa_sign_form_contact_mapping oa_sign_form_contact_mapping_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_contact_mapping
    ADD CONSTRAINT oa_sign_form_contact_mapping_pkey PRIMARY KEY (id);


--
-- Name: oa_sign_form_erp_link oa_sign_form_erp_link_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_erp_link
    ADD CONSTRAINT oa_sign_form_erp_link_pkey PRIMARY KEY (id);


--
-- Name: oa_sign_form_flow oa_sign_form_flow_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_flow
    ADD CONSTRAINT oa_sign_form_flow_pkey PRIMARY KEY (id);


--
-- Name: oa_sign_form oa_sign_form_form_no_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form
    ADD CONSTRAINT oa_sign_form_form_no_key UNIQUE (form_no);


--
-- Name: oa_sign_form oa_sign_form_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form
    ADD CONSTRAINT oa_sign_form_pkey PRIMARY KEY (id);


--
-- Name: oa_sign_form_template oa_sign_form_template_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_template
    ADD CONSTRAINT oa_sign_form_template_pkey PRIMARY KEY (id);


--
-- Name: oa_sign_form_template oa_sign_form_template_type_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_template
    ADD CONSTRAINT oa_sign_form_template_type_code_key UNIQUE (template_code);


--
-- Name: sys_role_dashboard_config role_dashboard_config_role_id_widget_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sys_role_dashboard_config
    ADD CONSTRAINT role_dashboard_config_role_id_widget_key_key UNIQUE (role_id, widget_key);


--
-- Name: erp_rpt_pivot_view_share rpt_pivot_view_share_pivot_view_id_target_type_target_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_rpt_pivot_view_share
    ADD CONSTRAINT rpt_pivot_view_share_pivot_view_id_target_type_target_id_key UNIQUE (pivot_view_id, target_type, target_id);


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
-- Name: attendance_records uq_attendance_records_employee_date; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_records
    ADD CONSTRAINT uq_attendance_records_employee_date UNIQUE (employee_id, s_date);


--
-- Name: attendance_dingtalk_card_records uq_dingtalk_card_records_user_time; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_dingtalk_card_records
    ADD CONSTRAINT uq_dingtalk_card_records_user_time UNIQUE (user_id, check_time);


--
-- Name: CONSTRAINT uq_dingtalk_card_records_user_time ON attendance_dingtalk_card_records; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON CONSTRAINT uq_dingtalk_card_records_user_time ON public.attendance_dingtalk_card_records IS '同一用户同一时间只能有一条打卡记录';


--
-- Name: attendance_hwatt_card_records uq_hwatt_card_records_employee_time; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_hwatt_card_records
    ADD CONSTRAINT uq_hwatt_card_records_employee_time UNIQUE (employee_id, card_time);


--
-- Name: CONSTRAINT uq_hwatt_card_records_employee_time ON attendance_hwatt_card_records; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON CONSTRAINT uq_hwatt_card_records_employee_time ON public.attendance_hwatt_card_records IS '同一员工同一时间只能有一条打卡记录';


--
-- Name: idx_attendance_employees_source; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_employees_source ON public.attendance_employees USING btree (source);


--
-- Name: idx_attendance_employees_system_employee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_employees_system_employee_id ON public.attendance_employees USING btree (system_employee_id);


--
-- Name: idx_attendance_event_declareds_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_event_declareds_record_id ON public.attendance_event_declareds USING btree (record_id);


--
-- Name: idx_attendance_holidays_s_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_holidays_s_date ON public.attendance_holidays USING btree (s_date);


--
-- Name: idx_attendance_holidays_year; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_holidays_year ON public.attendance_holidays USING btree (i_year);


--
-- Name: idx_attendance_records_employee_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_records_employee_date ON public.attendance_records USING btree (employee_id, s_date);


--
-- Name: idx_attendance_records_employee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_records_employee_id ON public.attendance_records USING btree (employee_id);


--
-- Name: idx_attendance_records_s_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attendance_records_s_date ON public.attendance_records USING btree (s_date);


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
-- Name: idx_dingtalk_card_records_sync; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dingtalk_card_records_sync ON public.attendance_dingtalk_card_records USING btree (user_id, work_date);


--
-- Name: idx_dingtalk_card_records_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dingtalk_card_records_user_id ON public.attendance_dingtalk_card_records USING btree (user_id);


--
-- Name: idx_dingtalk_card_records_work_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dingtalk_card_records_work_date ON public.attendance_dingtalk_card_records USING btree (work_date);


--
-- Name: idx_dingtalk_employees_dept; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dingtalk_employees_dept ON public.attendance_dingtalk_employees USING btree (department_id);


--
-- Name: idx_dingtalk_employees_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dingtalk_employees_user_id ON public.attendance_dingtalk_employees USING btree (user_id);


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
-- Name: idx_hwatt_card_records_card_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_hwatt_card_records_card_date ON public.attendance_hwatt_card_records USING btree (card_date);


--
-- Name: idx_hwatt_card_records_employee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_hwatt_card_records_employee_id ON public.attendance_hwatt_card_records USING btree (employee_id);


--
-- Name: idx_hwatt_card_records_sync; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_hwatt_card_records_sync ON public.attendance_hwatt_card_records USING btree (employee_id, card_date);


--
-- Name: idx_hwatt_employees_employee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_hwatt_employees_employee_id ON public.attendance_hwatt_employees USING btree (employee_id);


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
-- Name: idx_oa_attachment_sign_form_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_attachment_sign_form_id ON public.oa_sign_form_attachment USING btree (sign_form_id);


--
-- Name: idx_oa_print_log_form; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_print_log_form ON public.oa_print_log USING btree (sign_form_id);


--
-- Name: idx_oa_print_tpl_default; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_print_tpl_default ON public.oa_print_template USING btree (is_default) WHERE (is_default = true);


--
-- Name: idx_oa_print_tpl_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_print_tpl_type ON public.oa_print_template USING btree (sign_form_type_code);


--
-- Name: idx_oa_sign_contact_map_employee; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_contact_map_employee ON public.oa_sign_form_contact_mapping USING btree (employee_id);


--
-- Name: idx_oa_sign_contact_map_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_contact_map_type ON public.oa_sign_form_contact_mapping USING btree (contact_type);


--
-- Name: idx_oa_sign_contact_map_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_oa_sign_contact_map_unique ON public.oa_sign_form_contact_mapping USING btree (COALESCE(NULLIF(employee_id, 0), ('-1'::integer)::bigint), contact_type);


--
-- Name: idx_oa_sign_form_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_created_at ON public.oa_sign_form USING btree (created_at DESC);


--
-- Name: idx_oa_sign_form_erp_link_form_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_erp_link_form_id ON public.oa_sign_form_erp_link USING btree (sign_form_id);


--
-- Name: idx_oa_sign_form_erp_link_sync_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_erp_link_sync_status ON public.oa_sign_form_erp_link USING btree (sync_status);


--
-- Name: idx_oa_sign_form_erp_link_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_erp_link_type ON public.oa_sign_form_erp_link USING btree (link_type);


--
-- Name: idx_oa_sign_form_flow_form_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_flow_form_id ON public.oa_sign_form_flow USING btree (sign_form_id);


--
-- Name: idx_oa_sign_form_flow_operated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_flow_operated_at ON public.oa_sign_form_flow USING btree (operated_at DESC);


--
-- Name: idx_oa_sign_form_flow_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_flow_user_id ON public.oa_sign_form_flow USING btree (user_id);


--
-- Name: idx_oa_sign_form_form_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_form_date ON public.oa_sign_form USING btree (form_date DESC);


--
-- Name: idx_oa_sign_form_form_no; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_form_no ON public.oa_sign_form USING btree (form_no);


--
-- Name: idx_oa_sign_form_not_deleted; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_not_deleted ON public.oa_sign_form USING btree (is_deleted) WHERE (is_deleted = false);


--
-- Name: idx_oa_sign_form_proposer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_proposer ON public.oa_sign_form USING btree (proposer_id);


--
-- Name: idx_oa_sign_form_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_status ON public.oa_sign_form USING btree (status);


--
-- Name: idx_oa_sign_form_template_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_template_category ON public.oa_sign_form_template USING btree (category);


--
-- Name: idx_oa_sign_form_template_enabled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_template_enabled ON public.oa_sign_form_template USING btree (is_enabled);


--
-- Name: idx_oa_sign_form_template_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oa_sign_form_template_type ON public.oa_sign_form USING btree (template_code);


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
-- Name: idx_pivot_view_report_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pivot_view_report_user ON public.erp_rpt_pivot_view USING btree (report_id, user_id);


--
-- Name: idx_pivot_view_share_target; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pivot_view_share_target ON public.erp_rpt_pivot_view_share USING btree (target_type, target_id);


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
-- Name: oa_print_log oa_print_log_print_template_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_log
    ADD CONSTRAINT oa_print_log_print_template_id_fkey FOREIGN KEY (print_template_id) REFERENCES public.oa_print_template(id);


--
-- Name: oa_print_log oa_print_log_sign_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_log
    ADD CONSTRAINT oa_print_log_sign_form_id_fkey FOREIGN KEY (sign_form_id) REFERENCES public.oa_sign_form(id);


--
-- Name: oa_print_template oa_print_template_sign_form_type_code_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_print_template
    ADD CONSTRAINT oa_print_template_sign_form_type_code_fkey FOREIGN KEY (sign_form_type_code) REFERENCES public.oa_sign_form_template(template_code);


--
-- Name: oa_sign_form_attachment oa_sign_form_attachment_sign_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_attachment
    ADD CONSTRAINT oa_sign_form_attachment_sign_form_id_fkey FOREIGN KEY (sign_form_id) REFERENCES public.oa_sign_form(id) ON DELETE CASCADE;


--
-- Name: oa_sign_form_erp_link oa_sign_form_erp_link_sign_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_erp_link
    ADD CONSTRAINT oa_sign_form_erp_link_sign_form_id_fkey FOREIGN KEY (sign_form_id) REFERENCES public.oa_sign_form(id);


--
-- Name: oa_sign_form_flow oa_sign_form_flow_sign_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form_flow
    ADD CONSTRAINT oa_sign_form_flow_sign_form_id_fkey FOREIGN KEY (sign_form_id) REFERENCES public.oa_sign_form(id);


--
-- Name: oa_sign_form oa_sign_form_template_type_code_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oa_sign_form
    ADD CONSTRAINT oa_sign_form_template_type_code_fkey FOREIGN KEY (template_code) REFERENCES public.oa_sign_form_template(template_code);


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

\unrestrict CoAb5Lu2atcZgdVLFCPWCAShWDiL3198GhR4IySd4RFbkT5fRi2UNZc1CdlG5Yw

