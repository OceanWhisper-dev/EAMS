--
-- PostgreSQL database dump
--

\restrict 7FNQvLVNKwCFs9Kb65JPWh8uHW6Qkbcpwpi5ebKf888Vt8HRhhiihJxFLHVTJIe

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
-- Data for Name: attendance_day_types; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_day_types (id, day_type_name, day_type_caption, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
1	WorkDay	工作日	f	2026-05-27 15:13:45.508699	1	2026-05-27 15:13:45.508699	1
2	Duty	值班	f	2026-05-27 15:13:45.508699	1	2026-05-27 15:13:45.508699	1
3	Over	加班	f	2026-05-27 15:13:45.508699	1	2026-05-27 15:13:45.508699	1
4	DayOff	假日	f	2026-05-27 15:13:45.508699	1	2026-05-27 15:13:45.508699	1
5	Holiday	节日	f	2026-05-27 15:13:45.508699	1	2026-05-27 15:13:45.508699	1
6	Absence	缺勤	f	2026-05-27 15:13:45.508699	1	2026-05-27 15:13:45.508699	1
7	Leave	请假	f	2026-05-27 15:13:45.508699	1	2026-05-27 15:13:45.508699	1
\.


--
-- Data for Name: attendance_dingtalk_card_records; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_dingtalk_card_records (id, user_id, user_name, work_date, check_time, check_type, time_result, base_check_time, source_type, created_at, synced_at, is_deleted) FROM stdin;
\.


--
-- Data for Name: attendance_dingtalk_employees; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_dingtalk_employees (id, user_id, user_name, department_id, department_name, status, created_at, synced_at, is_deleted, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_employee_ref_scheme_classes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_employee_ref_scheme_classes (id, employee_id, class_id, period_no, eff_date, exp_date, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_employees; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_employees (id, employee_id, employee_name, is_deleted, created_at, created_by, updated_at, updated_by, source, hwatt_employee_id, system_employee_id) FROM stdin;
\.


--
-- Data for Name: attendance_event_declareds; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_event_declareds (id, event_description, fee, memo, check_man, manager, record_id, is_begin_time, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_fee_calculators; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_fee_calculators (id, day_type_id, range_a, range_b, range_price, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_holidays; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_holidays (id, i_year, s_date, s_name, b_time, e_time, s_description, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_hwatt_card_records; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_hwatt_card_records (id, employee_id, card_time, card_begin, card_end, created_at, synced_at, is_deleted, card_type_id, dev_id) FROM stdin;
\.


--
-- Data for Name: attendance_hwatt_employees; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_hwatt_employees (id, employee_id, employee_name, status, created_at, synced_at, is_deleted, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_plan_ref_classes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_plan_ref_classes (id, class_id, plan_id, period_no, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_plan_times; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_plan_times (id, plan_name, day_type_id, description, b_time, e_time, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Data for Name: attendance_records; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_records (id, employee_id, period_no, s_date, b_att_time, e_att_time, b_offset, e_offset, b_offset_fee, e_offset_fee, b_time, e_time, day_type_id, plan_id, class_id, is_deleted, created_at, created_by, updated_at, updated_by, fee) FROM stdin;
\.


--
-- Data for Name: attendance_scheme_classes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.attendance_scheme_classes (id, class_name, periods, class_description, class_periods, is_deleted, created_at, created_by, updated_at, updated_by) FROM stdin;
\.


--
-- Name: attendance_day_types_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_day_types_id_seq', 10, true);


--
-- Name: attendance_employee_ref_scheme_classes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_employee_ref_scheme_classes_id_seq', 62, true);


--
-- Name: attendance_employees_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_employees_id_seq', 128, true);


--
-- Name: attendance_event_declareds_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_event_declareds_id_seq', 524, true);


--
-- Name: attendance_fee_calculators_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_fee_calculators_id_seq', 14, true);


--
-- Name: attendance_holidays_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_holidays_id_seq', 184, true);


--
-- Name: attendance_plan_ref_classes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_plan_ref_classes_id_seq', 211, true);


--
-- Name: attendance_plan_times_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_plan_times_id_seq', 14, true);


--
-- Name: attendance_records_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_records_id_seq', 5469, true);


--
-- Name: attendance_scheme_classes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_scheme_classes_id_seq', 14, true);


--
-- Name: dingtalk_card_records_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.dingtalk_card_records_id_seq', 14545, true);


--
-- Name: dingtalk_employees_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.dingtalk_employees_id_seq', 87, true);


--
-- Name: hwatt_card_records_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.hwatt_card_records_id_seq', 6773, true);


--
-- Name: hwatt_employees_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.hwatt_employees_id_seq', 248, true);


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
-- Name: attendance_dingtalk_employees dingtalk_employees_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_dingtalk_employees
    ADD CONSTRAINT dingtalk_employees_user_id_key UNIQUE (user_id);


--
-- Name: attendance_hwatt_employees hwatt_employees_employee_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance_hwatt_employees
    ADD CONSTRAINT hwatt_employees_employee_id_key UNIQUE (employee_id);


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
-- PostgreSQL database dump complete
--

\unrestrict 7FNQvLVNKwCFs9Kb65JPWh8uHW6Qkbcpwpi5ebKf888Vt8HRhhiihJxFLHVTJIe

