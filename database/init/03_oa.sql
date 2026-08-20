--
-- PostgreSQL database dump
--

\restrict X38ZszXYu3fnEydXHChuxah3nZujcUVHBYpgPqCkrhKKQnnPzQ54W6AURCXmUd0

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
    CONSTRAINT oa_sign_form_status_check CHECK (((status)::text = ANY (ARRAY[('Draft'::character varying)::text, ('Pending'::character varying)::text, ('Approved'::character varying)::text, ('Rejected'::character varying)::text])))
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
    CONSTRAINT oa_sign_form_contact_mapping_contact_type_check CHECK (((contact_type)::text = ANY (ARRAY[('receiver'::character varying)::text, ('attender'::character varying)::text, ('cc'::character varying)::text])))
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
    CONSTRAINT oa_sign_form_erp_link_action_check CHECK (((action)::text = ANY (ARRAY[('read'::character varying)::text, ('write'::character varying)::text, ('readwrite'::character varying)::text]))),
    CONSTRAINT oa_sign_form_erp_link_link_type_check CHECK (((link_type)::text = ANY (ARRAY[('order'::character varying)::text, ('dispatch'::character varying)::text, ('product'::character varying)::text, ('customer'::character varying)::text, ('invoice'::character varying)::text]))),
    CONSTRAINT oa_sign_form_erp_link_sync_status_check CHECK (((sync_status)::text = ANY (ARRAY[('pending'::character varying)::text, ('synced'::character varying)::text, ('failed'::character varying)::text])))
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
    CONSTRAINT oa_sign_form_flow_action_check CHECK (((action)::text = ANY (ARRAY[('submit'::character varying)::text, ('approve'::character varying)::text, ('reject'::character varying)::text, ('withdraw'::character varying)::text, ('manual_approve'::character varying)::text]))),
    CONSTRAINT oa_sign_form_flow_role_type_check CHECK (((role_type)::text = ANY (ARRAY[('proposer'::character varying)::text, ('creator'::character varying)::text, ('reviewer'::character varying)::text, ('approver'::character varying)::text])))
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
-- Data for Name: oa_print_log; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_print_log (id, sign_form_id, print_template_id, printed_by, printed_by_name, printed_at) FROM stdin;
\.


--
-- Data for Name: oa_print_template; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_print_template (id, template_code, template_name, sign_form_type_code, is_default, content_html, is_enabled, created_at, updated_at) FROM stdin;
3	rebate_default	返款申请默认模板	rebate	t	<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n<style>\n  @page { size: A4; margin: 20mm 25mm; }\n  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }\n  h1 { text-align:center; font-size:18pt; }\n  table { width:100%; border-collapse:collapse; margin:12px 0; }\n  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }\n  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\n</style>\n</head><body>\n  <h1>返款申请</h1>\n  <p><strong>事由：</strong>{{title}}</p>\n  <p><strong>提案人：</strong>{{proposerName}}</p>\n  <h3>返款信息</h3>\n  <table><tr><th>返款金额</th><th>返款期间</th><th>折出订单编号</th></tr>\n  <tr><td>{{rebateAmount}}</td><td>{{rebatePeriod}}</td><td>{{sourceOrderNo}}</td></tr></table>\n  <div class="footer">打印时间：{{printDate}}</div>\n</body></html>	f	2026-07-06 09:24:17.683382+08	2026-07-08 11:12:01.882594+08
2	order_default	订购申请默认模板	order	t	<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n<style>\n  @page { size: A4; margin: 20mm 25mm; }\n  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }\n  h1 { text-align:center; font-size:18pt; }\n  table { width:100%; border-collapse:collapse; margin:12px 0; }\n  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }\n  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\n</style>\n</head><body>\n  <h1>订购申请</h1>\n  <p><strong>事由：</strong>{{title}}</p>\n  <p><strong>提案人：</strong>{{proposerName}}&nbsp;&nbsp;<strong>公司：</strong>{{companyCode}}</p>\n  <h3>订购明细</h3>\n  <table><tr><th>存货编码</th><th>存货名称</th><th>规格型号</th><th>数量</th><th>单位</th><th>执行价格</th></tr>\n  {{#orderDetails}}<tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{spec}}</td><td>{{quantity}}</td><td>{{unit}}</td><td>{{price}}</td></tr>{{/orderDetails}}\n  </table>\n  <p><strong>储运地址：</strong>{{storageAddress}}</p>\n  <div class="footer">打印时间：{{printDate}}</div>\n</body></html>	f	2026-07-06 09:24:17.683382+08	2026-07-08 11:12:01.882594+08
6	cross_month_default	跨月配购默认模板	cross_month	t	<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n<style>\n  @page { size: A4; margin: 20mm 25mm; }\n  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }\n  h1 { text-align:center; font-size:18pt; }\n  table { width:100%; border-collapse:collapse; margin:12px 0; }\n  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }\n  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\n</style>\n</head><body>\n  <h1>跨月配购</h1>\n  <p><strong>事由：</strong>{{title}}</p>\n  <table><tr><th>原订单编号</th><th>原订单配额</th><th>配购比例</th><th>剩余配额</th></tr>\n  <tr><td>{{originalOrderNo}}</td><td>{{originalQuota}}</td><td>{{purchaseRatio}}</td><td>{{remainingQuota}}</td></tr></table>\n  <div class="footer">打印时间：{{printDate}}</div>\n</body></html>	f	2026-07-06 09:24:17.683382+08	2026-07-08 11:12:01.882594+08
7	stock_prep_default	备货申请默认模板	stock_prep	t	<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n<style>\n  @page { size: A4; margin: 20mm 25mm; }\n  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }\n  h1 { text-align:center; font-size:18pt; }\n  table { width:100%; border-collapse:collapse; margin:12px 0; }\n  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }\n  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\n</style>\n</head><body>\n  <h1>备货申请</h1>\n  <p><strong>事由：</strong>{{title}}</p>\n  <h3>备货明细</h3>\n  <table><tr><th>商品编码</th><th>商品名称</th><th>备货数量</th><th>单位</th></tr>\n  {{#stockDetails}}<tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{quantity}}</td><td>{{unit}}</td></tr>{{/stockDetails}}\n  </table>\n  <p><strong>备货地址：</strong>{{stockAddress}}&nbsp;&nbsp;<strong>加备货费：</strong>{{withFee}}</p>\n  <div class="footer">打印时间：{{printDate}}</div>\n</body></html>	f	2026-07-06 09:24:17.683382+08	2026-07-08 11:12:01.882594+08
1	invoice_default	开票申请默认模板	invoice	t	<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n<style>\n  @page { size: A4; margin: 20mm 25mm; }\n  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }\n  .header { border-bottom:1px solid #000; padding-bottom:8px; margin-bottom:16px; }\n  .header .addr { font-size:10pt; color:#666; }\n  .header .proposer { font-size:11pt; font-weight:bold; }\n  h1 { text-align:center; font-size:20pt; font-weight:bold; letter-spacing:8px; }\n  table { width:100%; border-collapse:collapse; margin:12px 0; }\n  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }\n  .signature-area { margin-top:32px; }\n  .approval-box { border:2px solid #000; padding:12px; margin-top:24px; }\n  .footer { text-align:center; font-size:10pt; color:#999; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\n</style>\n</head><body>\n  <div class="header">\n    <div class="addr">Add：济南市历城区&nbsp;&nbsp;&nbsp;Fax：0531-88639863</div>\n    <div class="proposer">PROPOSER：{{companyCode}}</div>\n  </div>\n  <h1>签&nbsp;&nbsp;呈</h1>\n  <table>\n    <tr><td>TO</td><td>{{receiver}}</td><td>ATT</td><td>{{attender}}</td></tr>\n    <tr><td>CC</td><td>{{ccList}}</td><td>Date</td><td>{{createdAt}}</td></tr>\n  </table>\n  <h2>About：{{title}}</h2>\n  <h3>开票明细</h3>\n  <table><tr><th>商品编码</th><th>商品名称</th><th>数量</th><th>单位</th><th>单价</th><th>金额</th></tr>\n  {{#invoiceDetails}}<tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{quantity}}</td><td>{{unit}}</td><td>{{price}}</td><td>{{amount}}</td></tr>{{/invoiceDetails}}\n  </table>\n  {{#limitOrderNo}}<p>限单：{{limitOrderNo}}</p>{{/limitOrderNo}}\n  {{#shippingAddress}}<p>发货地址：{{shippingAddress}}</p>{{/shippingAddress}}\n  <div class="signature-area">\n    <p>{{printDate}}</p>\n    <p>提案人（签字）：______________&nbsp;&nbsp;制单人（签字）：______________</p>\n    <p>复核人（签字）：______________</p>\n  </div>\n  <div class="approval-box"><strong>是否同意：</strong>是（&nbsp;&nbsp;）签字：________&nbsp;&nbsp;否（&nbsp;&nbsp;）________</div>\n  <div class="footer">第 1 页 / 共 1 页</div>\n</body></html>	f	2026-07-06 09:24:17.683382+08	2026-07-08 11:12:01.882594+08
5	engineering_default	工程品订购默认模板	engineering	t	<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n<style>\n  @page { size: A4; margin: 20mm 25mm; }\n  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }\n  h1 { text-align:center; font-size:18pt; }\n  table { width:100%; border-collapse:collapse; margin:12px 0; }\n  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }\n  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\n</style>\n</head><body>\n  <h1>工程品订购</h1>\n  <p><strong>事由：</strong>{{title}}</p>\n  <h3>工程品明细</h3>\n  <table><tr><th>商品编码</th><th>商品名称</th><th>规格</th><th>数量</th><th>单位</th></tr>\n  {{#engDetails}}<tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{spec}}</td><td>{{quantity}}</td><td>{{unit}}</td></tr>{{/engDetails}}\n  </table>\n  <div class="footer">打印时间：{{printDate}}</div>\n</body></html>	f	2026-07-06 09:24:17.683382+08	2026-07-08 11:12:01.882594+08
4	below_policy_default	低于政策价默认模板	below_policy	t	<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n<style>\n  @page { size: A4; margin: 20mm 25mm; }\n  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }\n  h1 { text-align:center; font-size:18pt; }\n  table { width:100%; border-collapse:collapse; margin:12px 0; }\n  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }\n  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\n</style>\n</head><body>\n  <h1>低于政策价申请</h1>\n  <p><strong>事由：</strong>{{title}}</p>\n  <p><strong>提案人：</strong>{{proposerName}}&nbsp;&nbsp;<strong>公司：</strong>{{companyCode}}</p>\n  <table><tr><th>商品编码</th><th>商品名称</th><th>政策价</th><th>执行价</th><th>差额说明</th></tr>\n  <tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{policyPrice}}</td><td>{{execPrice}}</td><td>{{priceDiff}}</td></tr></table>\n  <div class="footer">打印时间：{{printDate}}</div>\n</body></html>	f	2026-07-06 09:24:17.683382+08	2026-07-08 11:12:01.882594+08
8	basic_default	基础模板默认打印	basic	f	<!DOCTYPE html>\r\r\n<html lang="zh-CN">\r\r\n<head><meta charset="UTF-8">\r\r\n<style>\r\r\n  @page { size: A4; margin: 15mm; }\r\r\n  body { width:210mm; margin:0 auto; font-family:"SimSun","宋体",serif; font-size:14px; line-height:1.6; padding:10px; box-sizing:border-box; }\r\r\n  table { border-collapse:collapse; width:100%; margin:6px 0; }\r\r\n  .border-table td { border:1px solid #333; padding:6px 10px; vertical-align:top; }\r\r\n  .no-border-table td { border:none; padding:2px 0; vertical-align:middle; }\r\r\n  .text-right { text-align:right; }\r\r\n  .title-main { font-size:36px; text-align:left; margin:18px 0; padding-left:20px; letter-spacing:10px; }\r\r\n  .wave-text { text-decoration:underline wavy black; text-decoration-thickness:1px; text-underline-offset:3px; }\r\r\n  .proposer-wrap-outer { background:black; padding:8px 18px; display:inline-block; }\r\r\n  .proposer-wrap-inner { background:blue; padding:4px 12px; white-space:nowrap; color:white; }\r\r\n  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }\r\r\n</style>\r\r\n</head><body>\r\r\n  <table class="no-border-table">\r\r\n    <tr>\r\r\n      <td width="65%">Add：济南市历城区<br/>Fax：0531-88639863</td>\r\r\n      <td width="35%" class="text-right">\r\r\n        <span class="proposer-wrap-outer"><span class="proposer-wrap-inner">PROPOSER：{{companyCode}}</span></span>\r\r\n      </td>\r\r\n    </tr>\r\r\n  </table>\r\r\n  <div class="title-main">签呈</div>\r\r\n  <table class="no-border-table">\r\r\n    <tr>\r\r\n      <td width="33%">TO:<span class="wave-text">{{receiver}}</span></td>\r\r\n      <td width="33%">ATT:<span class="wave-text">{{attender}}</span></td>\r\r\n      <td width="33%">CC：<span class="wave-text">{{ccList}}</span></td>\r\r\n    </tr>\r\r\n    <tr>\r\r\n      <td>Tel:0531-88888888</td>\r\r\n      <td>Date:<span class="wave-text">{{createdAt}}</span></td>\r\r\n      <td>Page: 1</td>\r\r\n    </tr>\r\r\n  </table>\r\r\n  <div class="about-row" style="display:flex;align-items:center;justify-content:space-between;margin:10px 0;">\r\r\n    <div>About：{{title}}</div>\r\r\n    \r\r\n  </div>\r\r\n  <table class="border-table">\r\r\n    <tr><td width="15%"></td><td>内　容　描　述</td></tr>\r\r\n    <tr><td>提案原因</td><td>{{reasonType}}</td></tr>\r\r\n    <tr><td>提案内容</td><td>{{reasonDesc}}</td></tr>\r\r\n    <tr>\r\r\n      <td rowspan="2">签呈品牌<br/>是否延续</td>\r\r\n      <td>是（{{brandContYn}}） 上次进货时间：{{brandLastDate}}；</td>\r\r\n    </tr>\r\r\n    <tr><td>否（{{brandContNn}}）　　差异：{{brandDiff}}</td></tr>\r\r\n    <tr>\r\r\n      <td rowspan="2">签呈价格<br/>是否延续</td>\r\r\n      <td>是（{{priceContYn}}） 上次进货时间：{{priceLastDate}}；</td>\r\r\n    </tr>\r\r\n    <tr><td>否（{{priceContNn}}）　　差异：{{priceDiff}}</td></tr>\r\r\n    <tr><td colspan="2">{{printYear}}年　　月　　日提案人（签字）：</td></tr>\r\r\n    <tr><td colspan="2">制单人（签字）：</td></tr>\r\r\n    <tr><td colspan="2">复核人（签字）：</td></tr>\r\r\n  </table>\r\r\n  <table class="border-table">\r\r\n    <tr><td rowspan="2" width="15%">是否同意</td><td>是（　　） 签字：</td></tr>\r\r\n    <tr><td>否（　　） 签字：</td></tr>\r\r\n  </table>\r\r\n  <div class="footer">第 1 页 / 共 1 页</div>\r\r\n</body></html>\r\r\n	f	2026-07-07 16:39:33.643222+08	2026-07-08 11:12:01.882594+08
16	basic_print_1783932053435	basic打印模板	basic	t	<!-- ======== 打印模板样式 ======== -->\r\r\n<style>\r\r\n  @page { size: A4; margin: 15mm; }\r\r\n  html, body { height: 100%; margin: 0; padding: 0; }\r\r\n  body { width: 210mm; min-height: 100%; margin: 0 auto; font-family: "SimSun", "宋体", serif; font-size: 14px; display: flex; flex-direction: column; padding: 10px; box-sizing: border-box; }\r\r\n  .page-body { flex: 1; display: flex; flex-direction: column; }\r\r\n  table { border-collapse: collapse; width: 100%; margin: 6px 0; }\r\r\n  .border-table td { border: 1px solid #333; padding: 9px 14px; vertical-align: top; }\r\r\n  .no-border-table td { border: none; padding: 3px 0; vertical-align: middle; }\r\r\n  .title-main + .no-border-table td { padding-left: 2em; }\r\r\n  #main-content-table { flex: 1; height: 100%; }\r\r\n  #content-row { height: 100%; }\r\r\n  #content-cell { height: 100%; }\r\r\n  .text-right { text-align: right; }\r\r\n  .title-main { font-size: 40px; text-align: left; margin: 10px 0; padding-left: 28px; letter-spacing: 10px; }\r\r\n  .wave-text { text-decoration: underline dashed black; text-decoration-thickness: 1px; text-underline-offset: 3px; }\r\r\n  .proposer-wrap-outer { background: black; padding: 16px 18px; display: inline-block; -webkit-print-color-adjust: exact; print-color-adjust: exact; }\r\r\n  .proposer-wrap-inner { background: #87CEEB; padding: 4px 12px; white-space: nowrap; color: black; -webkit-print-color-adjust: exact; print-color-adjust: exact; }\r\r\n  .about-row { display: flex; align-items: center; justify-content: space-between; margin: 10px 0 5px 0; gap: 12px; font-size: 16px; font-family: "SimSun", "宋体", serif; }\r\r\n  .about-row > div:first-child { padding-left: 2em; }\r\r\n  .about-row + .border-table { margin-top: 0; }\r\r\n  .customer-info-row { display: flex; align-items: center; gap: 8px; }\r\r\n  .checkmark { font-weight: bold; }\r\r\n  .signature-space { letter-spacing: 8px; }\r\r\n  .rich-text-display { min-height: 40px; }\r\r\n</style>\r\r\n\r\r\n<!-- ======== 页面主体（flex 撑满） ======== -->\r\r\n<div class="page-body">\r\r\n\r\r\n<!-- ======== 顶部无框双栏：Add/Fax + PROPOSER ======== -->\r\r\n<table class="no-border-table">\r\r\n  <tr>\r\r\n    <td width="65%">\r\r\n      Add：{{addText}}<br />\r\r\n      Fax：{{fax}}\r\r\n    </td>\r\r\n    <td width="35%" class="text-right">\r\r\n      <span class="proposer-wrap-outer">\r\r\n        <span class="proposer-wrap-inner">\r\r\n          PROPOSER：{{companyCode}}\r\r\n        </span>\r\r\n      </span>\r\r\n    </td>\r\r\n  </tr>\r\r\n</table>\r\r\n\r\r\n<!-- ======== 主标题 ======== -->\r\r\n<div class="title-main">签呈</div>\r\r\n\r\r\n<!-- ======== TO / ATT / CC 三栏 ======== -->\r\r\n<table class="no-border-table">\r\r\n  <tr>\r\r\n    <td width="33%">TO：<span class="wave-text">{{receiver}}</span></td>\r\r\n    <td width="33%">ATT：<span class="wave-text">{{attender}}</span></td>\r\r\n    <td width="33%">CC：<span class="wave-text">{{ccList}}</span></td>\r\r\n  </tr>\r\r\n  <tr>\r\r\n    <td>Tel：<span class="wave-text">{{tel}}</span></td>\r\r\n    <td>Date：<span class="wave-text">{{date}}</span></td>\r\r\n    <td>Page：<span class="wave-text">{{page}}</span></td>\r\r\n  </tr>\r\r\n</table>\r\r\n\r\r\n<!-- ======== About 行 ======== -->\r\r\n<div class="about-row">\r\r\n  <div>About：{{aboutText}}</div>\r\r\n  \r\r\n</div>\r\r\n\r\r\n<!-- ======== 主体内容带边框表格 ======== -->\r\r\n<table class="border-table" id="main-content-table">\r\r\n  <tr>\r\r\n    <td width="15%" style="font-weight:bold;">&#xF006;</td>\r\r\n    <td style="font-weight:bold;">内　容　描　述</td>\r\r\n  </tr>\r\r\n  <tr>\r\r\n    <td>提案原因</td>\r\r\n    <td>{{reasonType}}</td>\r\r\n  </tr>\r\r\n  <tr id="content-row">\r\r\n    <td>提案内容</td>\r\r\n    <td id="content-cell">\r\r\n      <div class="rich-text-display">{{reasonDesc}}</div>\r\r\n    </td>\r\r\n  </tr>\r\r\n\r\r\n  <!-- 品牌是否延续 -->\r\r\n  <tr>\r\r\n    <td rowspan="2">签呈品牌<br />是否延续</td>\r\r\n    <td>是（<span class="checkmark">{{brandContYn}}</span>）　上次进货时间：{{brandLastDate}}</td>\r\r\n  </tr>\r\r\n  <tr>\r\r\n    <td>否（<span class="checkmark">{{brandContNn}}</span>）　　差异：{{brandDiff}}</td>\r\r\n  </tr>\r\r\n\r\r\n  <!-- 价格是否延续 -->\r\r\n  <tr>\r\r\n    <td rowspan="2">签呈价格<br />是否延续</td>\r\r\n    <td>是（<span class="checkmark">{{priceContYn}}</span>）　上次进货时间：{{priceLastDate}}</td>\r\r\n  </tr>\r\r\n  <tr>\r\r\n    <td>否（<span class="checkmark">{{priceContNn}}</span>）　　差异：{{priceDiff}}</td>\r\r\n  </tr>\r\r\n\r\r\n  <!-- 签字行 -->\r\r\n  <tr>\r\r\n    <td colspan="2">2026年　　月　　日提案人（签字）：</td>\r\r\n  </tr>\r\r\n  <tr>\r\r\n    <td colspan="2">制单人（签字）：</td>\r\r\n  </tr>\r\r\n  <tr>\r\r\n    <td colspan="2">复核人（签字）：</td>\r\r\n  </tr>\r\r\n</table>\r\r\n\r\r\n<!-- ======== 审批栏 ======== -->\r\r\n<table class="border-table" style="margin-top: 16px;">\r\r\n  <tr>\r\r\n    <td rowspan="2" width="15%">是否同意</td>\r\r\n    <td style="padding-top:23px;padding-bottom:23px;">是（<span class="signature-space">&emsp;&emsp;</span>）签字：</td>\r\r\n  </tr>\r\r\n  <tr>\r\r\n    <td style="padding-top:23px;padding-bottom:23px;">否（<span class="signature-space">&emsp;&emsp;</span>）签字：</td>\r\r\n  </tr>\r\r\n</table>\r\r\n\r\r\n</div><!-- /.page-body -->\r\r\n	t	2026-07-13 08:40:54.889909+08	2026-07-31 04:16:50.390845+08
\.


--
-- Data for Name: oa_sign_form; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_sign_form (id, form_no, template_code, title, content_data, proposer_id, proposer_name, company_code, receiver, attender, cc_list, brand_continuation, price_continuation, limit_order_no, shipping_address, freight_payer, status, approved_by, approved_at, created_by, created_at, updated_by, updated_at, is_deleted, customer_info, form_date) FROM stdin;
\.


--
-- Data for Name: oa_sign_form_attachment; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_sign_form_attachment (id, sign_form_id, file_name, file_type, file_size, file_data, uploaded_by, uploaded_at) FROM stdin;
\.


--
-- Data for Name: oa_sign_form_contact_mapping; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_sign_form_contact_mapping (id, employee_id, contact_type, sort_order, created_at, display_name, department) FROM stdin;
\.


--
-- Data for Name: oa_sign_form_erp_link; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_sign_form_erp_link (id, sign_form_id, link_type, erp_table, erp_field, erp_key, erp_code, action, sync_status, sync_result, sync_at, created_at) FROM stdin;
\.


--
-- Data for Name: oa_sign_form_flow; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_sign_form_flow (id, sign_form_id, user_id, user_name, role_type, action, comment, operated_at) FROM stdin;
\.


--
-- Data for Name: oa_sign_form_template; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.oa_sign_form_template (id, template_code, template_name, category, fields_config, layout_config, erp_read_config, erp_write_config, is_system, version, is_enabled, created_at, updated_at, layout_html, layout_css) FROM stdin;
2	order	订购申请	purchase	{"sections": [{"key": "reason", "type": "system", "label": "提案原因", "fields": [{"key": "reasonType", "type": "select", "label": "原因分类", "order": 1, "options": ["订购", "补货", "新客户首单"], "required": true}, {"key": "reasonDesc", "type": "richtext", "label": "原因说明", "order": 2}]}, {"key": "orderDetails", "type": "table", "label": "订购明细", "fields": [{"key": "productCode", "type": "erp-product-ref", "label": "存货编码", "order": 1}, {"key": "productName", "type": "text", "label": "存货名称", "order": 2, "erpAutoFill": "productCode → cInvName"}, {"key": "spec", "type": "text", "label": "规格型号", "order": 3, "erpAutoFill": "productCode → cInvStd"}, {"key": "quantity", "type": "number", "label": "数量", "order": 4, "required": true}, {"key": "unit", "type": "text", "label": "单位", "order": 5, "erpAutoFill": "productCode → cComUnitName"}, {"key": "price", "type": "number", "label": "执行价格", "order": 6}]}, {"key": "storage", "type": "form", "label": "储运信息", "fields": [{"key": "storageAddress", "type": "text", "label": "储运地址", "order": 1}]}]}	{}	{"products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}}	{"order": {"targetTable": "Dispatch", "fieldMapping": {"quantity": "iQuantity", "productCode": "cInvCode"}}}	f	6	f	2026-07-02 15:00:47.745226+08	2026-07-08 11:12:01.882594+08	\N	\N
3	rebate	返款申请	finance	{"sections": [{"key": "reason", "type": "system", "label": "提案原因", "fields": [{"key": "reasonType", "type": "select", "label": "原因分类", "order": 1, "options": ["次月返款", "季度返款", "年度返款", "促销返款"]}, {"key": "reasonDesc", "type": "textarea", "label": "返款说明", "order": 2, "required": true}]}, {"key": "rebateInfo", "type": "form", "label": "返款信息", "fields": [{"key": "rebateAmount", "type": "number", "label": "返款金额", "order": 1, "required": true}, {"key": "rebatePeriod", "type": "text", "label": "返款期间", "order": 2, "required": true, "placeholder": "如 2026年1月-3月"}, {"key": "sourceOrderNo", "type": "text", "label": "折出订单编号", "order": 3}]}]}	{}	{}	{}	f	6	f	2026-07-02 15:00:47.745226+08	2026-07-08 11:12:01.882594+08	\N	\N
4	engineering	工程品订购	purchase	{"sections": [{"key": "reason", "type": "system", "label": "提案原因", "fields": [{"key": "reasonType", "type": "select", "label": "原因分类", "order": 1, "options": ["工程项目", "投标", "样品"]}, {"key": "reasonDesc", "type": "textarea", "label": "项目说明", "order": 2}]}, {"key": "engDetails", "type": "table", "label": "工程品明细", "fields": [{"key": "productCode", "type": "erp-product-ref", "label": "商品编码", "order": 1}, {"key": "productName", "type": "text", "label": "商品名称", "order": 2, "erpAutoFill": "productCode → cInvName"}, {"key": "spec", "type": "text", "label": "规格", "order": 3, "erpAutoFill": "productCode → cInvStd"}, {"key": "quantity", "type": "number", "label": "数量", "order": 4, "required": true}, {"key": "unit", "type": "text", "label": "单位", "order": 5, "erpAutoFill": "productCode → cComUnitName"}]}, {"key": "freight", "type": "form", "label": "运费", "fields": [{"key": "freightPayer", "type": "select", "label": "运费方", "order": 1, "options": ["供方付", "需方付", "各付一半"]}]}]}	{}	{"products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}}	{}	f	6	f	2026-07-02 15:00:47.745226+08	2026-07-08 11:12:01.882594+08	\N	\N
5	below_policy	低于政策价申请	price	{"sections": [{"key": "reason", "type": "system", "label": "提案原因", "fields": [{"key": "reasonType", "type": "select", "label": "原因分类", "order": 1, "options": ["竞争报价", "老客户优惠", "批量折扣", "清仓处理"]}, {"key": "reasonDesc", "type": "textarea", "label": "低价原因说明", "order": 2, "required": true}]}, {"key": "priceInfo", "type": "form", "label": "价格信息", "fields": [{"key": "productCode", "type": "erp-product-ref", "label": "商品编码", "order": 1}, {"key": "productName", "type": "text", "label": "商品名称", "order": 2, "erpAutoFill": "productCode → cInvName"}, {"key": "policyPrice", "type": "number", "label": "政策价", "order": 3, "required": true}, {"key": "execPrice", "type": "number", "label": "执行价", "order": 4, "required": true}, {"key": "priceDiff", "type": "text", "label": "差额说明", "order": 5, "required": true}]}]}	{}	{"products": {"querySql": "SELECT cInvCode, cInvName, cInvStd FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}}	{}	f	6	f	2026-07-02 15:00:47.745226+08	2026-07-08 11:12:01.882594+08	\N	\N
6	cross_month	跨月配购	purchase	{"sections": [{"key": "reason", "type": "system", "label": "提案原因", "fields": [{"key": "reasonDesc", "type": "textarea", "label": "配购说明", "order": 1, "required": true}]}, {"key": "quotaInfo", "type": "form", "label": "配额信息", "fields": [{"key": "originalOrderNo", "type": "text", "label": "原订单编号", "order": 1, "required": true}, {"key": "originalQuota", "type": "number", "label": "原订单配额", "order": 2, "required": true}, {"key": "purchaseRatio", "type": "text", "label": "配购比例", "order": 3, "placeholder": "如 30%"}, {"key": "remainingQuota", "type": "number", "label": "剩余配额", "order": 4}]}]}	{}	{"orders": {"querySql": "SELECT cSOCode, cCusCode, cCusName, iMoney FROM SO_SOMain WHERE cSOCode = @orderCode"}}	{}	f	6	f	2026-07-02 15:00:47.745226+08	2026-07-08 11:12:01.882594+08	\N	\N
1	invoice	开票申请	finance	{"sections": [{"key": "reason", "type": "system", "label": "提案原因", "fields": [{"key": "reasonType", "type": "select", "label": "原因分类", "order": 1, "options": ["开票", "补开发票", "变更开票"], "required": true}, {"key": "reasonDesc", "type": "richtext", "label": "原因说明", "order": 2}]}, {"key": "invoiceDetails", "type": "table", "label": "开票明细", "fields": [{"key": "productCode", "type": "erp-product-ref", "label": "商品编码", "order": 1}, {"key": "productName", "type": "text", "label": "商品名称", "order": 2, "erpAutoFill": "productCode → cInvName"}, {"key": "spec", "type": "text", "label": "规格型号", "order": 3, "erpAutoFill": "productCode → cInvStd"}, {"key": "quantity", "type": "number", "label": "数量", "order": 4, "required": true}, {"key": "unit", "type": "text", "label": "单位", "order": 5, "erpAutoFill": "productCode → cComUnitName"}, {"key": "price", "type": "number", "label": "单价", "order": 6}, {"key": "amount", "type": "number", "label": "金额", "order": 7}]}, {"key": "changeDetails", "type": "table", "label": "变更明细", "fields": [{"key": "beforeProductCode", "type": "erp-product-ref", "label": "变更前商品编码", "order": 1}, {"key": "beforeProductName", "type": "text", "label": "变更前商品名称", "order": 2, "erpAutoFill": "productCode → cInvName"}, {"key": "beforeUnit", "type": "text", "label": "变更前单位", "order": 3, "erpAutoFill": "productCode → cComUnitName"}, {"key": "beforeQuantity", "type": "number", "label": "变更前数量", "order": 4}, {"key": "beforePrice", "type": "number", "label": "变更前单价", "order": 5}, {"key": "afterProductCode", "type": "erp-product-ref", "label": "变更后商品编码", "order": 6}, {"key": "afterProductName", "type": "text", "label": "变更后商品名称", "order": 7, "erpAutoFill": "productCode → cInvName"}, {"key": "afterUnit", "type": "text", "label": "变更后单位", "order": 8, "erpAutoFill": "productCode → cComUnitName"}, {"key": "afterQuantity", "type": "number", "label": "变更后数量", "order": 9}, {"key": "afterPrice", "type": "number", "label": "变更后单价", "order": 10}, {"key": "changeReason", "type": "textarea", "label": "变更原因", "order": 11}], "visibleWhen": {"field": "reasonType", "value": "变更开票"}}, {"key": "payment", "type": "form", "label": "办款方式", "fields": [{"key": "paymentMethod", "type": "select", "label": "办款方式", "order": 1, "options": ["现款", "月结", "账期", "承兑"]}, {"key": "invoiceName", "type": "text", "label": "开票名称", "order": 2, "required": true}, {"key": "invoiceTaxNo", "type": "text", "label": "税号", "order": 3}]}]}	{}	{"products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}}	{"order": {"targetTable": "SaleBill", "fieldMapping": {"price": "iPrice", "quantity": "iQuantity", "productCode": "cInvCode"}}}	f	6	f	2026-07-02 15:00:47.745226+08	2026-07-08 11:12:01.882594+08	\N	\N
7	stock_prep	备货申请	logistics	{"sections": [{"key": "reason", "type": "system", "label": "提案原因", "fields": [{"key": "reasonType", "type": "select", "label": "原因分类", "order": 1, "options": ["常规备货", "促销备货", "不加备货费备货"]}, {"key": "reasonDesc", "type": "textarea", "label": "备货说明", "order": 2}]}, {"key": "stockDetails", "type": "table", "label": "备货明细", "fields": [{"key": "productCode", "type": "erp-product-ref", "label": "商品编码", "order": 1}, {"key": "productName", "type": "text", "label": "商品名称", "order": 2, "erpAutoFill": "productCode → cInvName"}, {"key": "quantity", "type": "number", "label": "备货数量", "order": 3, "required": true}, {"key": "unit", "type": "text", "label": "单位", "order": 4, "erpAutoFill": "productCode → cComUnitName"}]}, {"key": "stockInfo", "type": "form", "label": "备货信息", "fields": [{"key": "stockAddress", "type": "text", "label": "备货地址", "order": 1}, {"key": "withFee", "type": "select", "label": "是否加备货费", "order": 2, "options": ["是", "否"]}]}]}	{}	{"products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}}	{}	f	6	f	2026-07-02 15:00:47.745226+08	2026-07-08 11:12:01.882594+08	\N	\N
44	basic			[]	{"form": {"size": "default", "inline": false, "labelWidth": "125px", "labelPosition": "right", "hideRequiredAsterisk": false}, "size": "small", "resetBtn": {"show": false, "innerText": "重置"}, "submitBtn": {"show": true, "innerText": "提交"}, "labelWidth": "auto", "labelPosition": "top", "hideRequiredAsterisk": false}	\N	\N	t	16	t	2026-07-07 16:39:33.643222+08	2026-07-31 04:16:50.38804+08	\n<!-- ======== 顶部无框双栏：Add/Fax + PROPOSER ======== -->\n<table class="no-border-table">\n  <tr>\n    <td width="65%">\n      Add：{{ modelValue.addText || '济南市历城区' }}<br />\n      Fax：{{ modelValue.fax || '0531-88639863' }}\n    </td>\n    <td width="35%" class="text-right">\n      <span class="proposer-wrap-outer">\n        <span class="proposer-wrap-inner">\n          PROPOSER：{{ modelValue.companyCode || '公司W2026010101' }}\n        </span>\n      </span>\n    </td>\n  </tr>\n</table>\n\n<!-- ======== 主标题 ======== -->\n<div class="title-main">签呈</div>\n\n<!-- ======== TO / ATT / CC 三栏 ======== -->\n<table class="no-border-table">\n  <tr>\n    <td width="33%">{{ fieldLabels?.receiver || 'TO' }}：\n      <template v-if="readonly"><span class="wave-text">{{ modelValue.receiver || '' }}</span></template>\n      <el-select v-else v-model="modelValue.receiver" filterable clearable size="small" style="width:140px" placeholder="选择">\n        <el-option v-for="opt in (contactOptions?.receiver || [])" :key="opt.value" :label="opt.label" :value="opt.value" />\n      </el-select>\n    </td>\n    <td width="33%">{{ fieldLabels?.attender || 'ATT' }}：\n      <template v-if="readonly"><span class="wave-text">{{ modelValue.attender || '' }}</span></template>\n      <el-select v-else v-model="modelValue.attender" filterable clearable size="small" style="width:140px" placeholder="选择">\n        <el-option v-for="opt in (contactOptions?.attender || [])" :key="opt.value" :label="opt.label" :value="opt.value" />\n      </el-select>\n    </td>\n    <td width="33%">{{ fieldLabels?.ccList || 'CC' }}：\n      <template v-if="readonly"><span class="wave-text">{{ modelValue.ccList || '' }}</span></template>\n      <el-select v-else v-model="modelValue.ccList" filterable clearable size="small" style="width:140px" placeholder="选择">\n        <el-option v-for="opt in (contactOptions?.ccList || [])" :key="opt.value" :label="opt.label" :value="opt.value" />\n      </el-select>\n    </td>\n  </tr>\n  <tr>\n    <td>{{ fieldLabels?.tel || 'Tel' }}：<span class="wave-text">{{ modelValue.tel || '0531-88639870' }}</span></td>\n    <td>{{ fieldLabels?.date || 'Date' }}：\n      <template v-if="readonly"><span class="wave-text">{{ modelValue.date || '' }}</span></template>\n      <el-date-picker v-else v-model="modelValue.date" type="date" value-format="YYYY-MM-DD" size="small" style="width:140px" />\n    </td>\n    <td>{{ fieldLabels?.page || 'Page' }}：<span class="wave-text">{{ modelValue.page || '' }}</span></td>\n  </tr>\n</table>\n\n<!-- ======== About 行 ======== -->\n<div class="about-row">\n  <div>About：\n    <template v-if="readonly">{{ modelValue.aboutText || '关于 ____(____) 政策申请' }}</template>\n    <el-input v-else v-model="modelValue.aboutText" size="small" placeholder="关于 {客户简称(所属地区)} 政策申请" style="width:400px" />\n  </div>\n  <div class="customer-info-row">\n    <span>{{ fieldLabels?.customerInfo || '客户信息' }}：</span>\n    <template v-if="readonly">\n      <span class="readonly-value">{{ modelValue.customerInfo }}</span>\n    </template>\n    <template v-else>\n      <el-input v-model="modelValue.customerInfo" placeholder="请填写客户信息" class="customer-input" size="small"\n        @keyup.enter="onCustomerEnter?.(modelValue.customerInfo)" />\n      <el-button class="ref-btn" size="small" @click="onCustomerRef?.()">参照</el-button>\n    </template>\n  </div>\n</div>\n\n<!-- ======== 主体内容带边框表格 ======== -->\n<table class="border-table">\n  <tr>\n    <td width="15%" style="font-weight:bold;">&#xF006;</td>\n    <td style="font-weight:bold;">{{ fieldLabels?._contentHeader || '内　容　描　述' }}</td>\n  </tr>\n  <tr>\n    <td>{{ fieldLabels?.reasonType || '提案原因' }}</td>\n    <td>\n      <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;">\n        <template v-if="readonly">{{ modelValue.reasonType }}</template>\n        <el-input v-else v-model="modelValue.reasonType" size="small" placeholder="输入提案原因" style="flex:1;min-width:120px;" />\n      </div>\n    </td>\n  </tr>\n  <tr>\n    <td>{{ fieldLabels?.reasonDesc || '提案内容' }}</td>\n    <td>\n      <template v-if="readonly">\n        <div class="rich-text-display" v-html="modelValue.reasonDesc"></div>\n      </template>\n      <RichTextEditor v-else v-model="modelValue.reasonDesc" placeholder="输入提案内容" />\n    </td>\n  </tr>\n\n  <!-- 品牌是否延续 -->\n  <tr>\n    <td rowspan="2" v-html="fieldLabels?.brandContinued || '签呈品牌<br />是否延续'"></td>\n    <td>\n      <template v-if="readonly">\n        {{ modelValue.brandContinued === '是' ? '是（&#10003;）' : '否（ ）' }}\n        <span v-if="modelValue.brandContinued === '是'">　上次进货时间：{{ modelValue.brandLastDate }}</span>\n      </template>\n      <template v-else>\n        <el-radio-group v-model="modelValue.brandContinued" size="small">\n          <el-radio value="是">是（{{ modelValue.brandContinued === '是' ? '✓' : ' ' }}）</el-radio>\n          <el-radio value="否">否（{{ modelValue.brandContinued === '否' ? '✓' : ' ' }}）</el-radio>\n        </el-radio-group>\n        <span v-if="modelValue.brandContinued === '是'" style="margin-left:8px;">\n          上次进货时间：\n          <el-input v-model="modelValue.brandLastDate" size="small" placeholder="输入日期" style="width:140px" />\n        </span>\n      </template>\n    </td>\n  </tr>\n  <tr>\n    <td v-if="readonly">\n      <template v-if="modelValue.brandContinued === '否'">差异：{{ modelValue.brandDiff }}</template>\n      <template v-else>差异：</template>\n    </td>\n    <td v-else>\n      <template v-if="modelValue.brandContinued === '否'">\n        差异：<el-input v-model="modelValue.brandDiff" size="small" style="width:300px" placeholder="输入差异说明" />\n      </template>\n      <template v-else>\n        差异：<span style="color:#999;">（无需填写）</span>\n      </template>\n    </td>\n  </tr>\n\n  <!-- 价格是否延续 -->\n  <tr>\n    <td rowspan="2" v-html="fieldLabels?.priceContinued || '签呈价格<br />是否延续'"></td>\n    <td>\n      <template v-if="readonly">\n        {{ modelValue.priceContinued === '是' ? '是（ ）' : '否（&#10003;）' }}\n        <span v-if="modelValue.priceContinued === '是'">　上次进货时间：{{ modelValue.priceLastDate }}</span>\n      </template>\n      <template v-else>\n        <el-radio-group v-model="modelValue.priceContinued" size="small">\n          <el-radio value="是">是（{{ modelValue.priceContinued === '是' ? '✓' : ' ' }}）</el-radio>\n          <el-radio value="否">否（{{ modelValue.priceContinued === '否' ? '✓' : ' ' }}）</el-radio>\n        </el-radio-group>\n        <span v-if="modelValue.priceContinued === '是'" style="margin-left:8px;">\n          上次进货时间：\n          <el-input v-model="modelValue.priceLastDate" size="small" placeholder="输入日期" style="width:140px" />\n        </span>\n      </template>\n    </td>\n  </tr>\n  <tr>\n    <td v-if="readonly">\n      <template v-if="modelValue.priceContinued === '否'">差异：{{ modelValue.priceDiff }}</template>\n      <template v-else>差异：</template>\n    </td>\n    <td v-else>\n      <template v-if="modelValue.priceContinued === '否'">\n        差异：<el-input v-model="modelValue.priceDiff" size="small" style="width:300px" placeholder="输入差异说明" />\n      </template>\n      <template v-else>\n        差异：<span style="color:#999;">（无需填写）</span>\n      </template>\n    </td>\n  </tr>\n\n  <!-- 签字行 -->\n  <tr>\n    <td colspan="2">2026年　　月　　日提案人（签字）：</td>\n  </tr>\n  <tr>\n    <td colspan="2">制单人（签字）：</td>\n  </tr>\n  <tr>\n    <td colspan="2">复核人（签字）：</td>\n  </tr>\n</table>\n\n<!-- ======== 审批栏 ======== -->\n<table class="border-table" style="margin-top: 16px;">\n  <tr>\n    <td rowspan="2" width="15%">{{ fieldLabels?._approval || '是否同意' }}</td>\n    <td>\n      是（<span class="signature-space">{{ modelValue.agreeSign || '&emsp;&emsp;' }}</span>）签字：{{ modelValue.agreeSign || '' }}\n    </td>\n  </tr>\n  <tr>\n    <td>\n      否（<span class="signature-space">{{ modelValue.rejectSign || '&emsp;&emsp;' }}</span>）签字：{{ modelValue.rejectSign || '' }}\n    </td>\n  </tr>\n</table>\n	\n.sign-form-renderer {\n  font-family: "SimSun", "宋体", serif;\n  font-size: 14px;\n  line-height: 1.6;\n  padding: 10px;\n  box-sizing: border-box;\n  max-width: 210mm;\n  margin: 0 auto;\n}\ntable {\n  border-collapse: collapse;\n  width: 100%;\n  margin: 6px 0;\n}\n.border-table td {\n  border: 1px solid #333;\n  padding: 9px 14px;\n  vertical-align: top;\n}\n.no-border-table td {\n  border: none;\n  padding: 3px 0;\n  vertical-align: middle;\n}\n.title-main + .no-border-table td {\n  padding-left: 2em;\n}\n.text-right { text-align: right; }\n.title-main {\n  font-size: 40px;\n  text-align: left;\n  margin: 10px 0;\n  padding-left: 28px;\n  letter-spacing: 10px;\n}\n.wave-text {\n  text-decoration: underline dashed black;\n  text-decoration-thickness: 1px;\n  text-underline-offset: 3px;\n}\n.proposer-wrap-outer {\n  background: black;\n  padding: 16px 18px;\n  display: inline-block;\n}\n.proposer-wrap-inner {\n  background: #87CEEB;\n  padding: 4px 12px;\n  white-space: nowrap;\n  color: black;\n}\n.about-row {\n  display: flex;\n  align-items: center;\n  justify-content: space-between;\n  margin: 10px 0 5px 0;\n  gap: 12px;\n  font-size: 16px;\n  font-family: "SimSun", "宋体", serif;\n}\n.about-row + .border-table {\n  margin-top: 0;\n}\n.about-row > div:first-child {\n  padding-left: 2em;\n}\n.customer-info-row {\n  display: flex;\n  align-items: center;\n  gap: 8px;\n}\n.customer-info-row .el-input.customer-input {\n  width: 160px;\n}\n.ref-btn {\n  border: 1px solid #333;\n  background: #f5f5f5;\n  font-family: "SimSun", "宋体";\n  font-size: 14px;\n  cursor: pointer;\n}\n.readonly-value {\n  padding: 2px 6px;\n  border-bottom: 1px solid #999;\n  min-width: 80px;\n  display: inline-block;\n}\n.signature-space { letter-spacing: 8px; }\n.rich-text-display { min-height: 40px; }\n
\.


--
-- Name: oa_print_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_print_log_id_seq', 28, true);


--
-- Name: oa_print_template_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_print_template_id_seq', 16, true);


--
-- Name: oa_sign_form_attachment_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_sign_form_attachment_id_seq', 1, true);


--
-- Name: oa_sign_form_contact_mapping_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_sign_form_contact_mapping_id_seq', 22, true);


--
-- Name: oa_sign_form_erp_link_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_sign_form_erp_link_id_seq', 1, false);


--
-- Name: oa_sign_form_flow_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_sign_form_flow_id_seq', 4, true);


--
-- Name: oa_sign_form_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_sign_form_id_seq', 18, true);


--
-- Name: oa_sign_form_template_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.oa_sign_form_template_id_seq', 52, true);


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
-- PostgreSQL database dump complete
--

\unrestrict X38ZszXYu3fnEydXHChuxah3nZujcUVHBYpgPqCkrhKKQnnPzQ54W6AURCXmUd0

