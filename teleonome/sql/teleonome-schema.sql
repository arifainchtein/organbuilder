-- The Teleonome database schema: a schema-only dump (no data) of AnnabelleTeleonome, 2026-12-18 (PostgreSQL 17),
-- without the daily tables (telepathon_/remembereddenewords_/mutationevent_/commandrequests_<date>), which the organs make
-- themselves. createteleonome.sh loads it into a new, empty database "teleonome".
--
-- PostgreSQL database dump
--


-- Dumped from database version 17.7 (Debian 17.7-0+deb13u1)
-- Dumped by pg_dump version 17.7 (Debian 17.7-0+deb13u1)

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
-- Name: commandupdatenotify(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.commandupdatenotify() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM pg_notify('CommandRequesUpdates', row_to_json(NEW)::text);
    RETURN new;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: commandrequests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commandrequests (
    id bigint NOT NULL,
    createdon bigint,
    executedon bigint,
    command character varying(500) NOT NULL,
    status character varying(500) NOT NULL,
    clientip character varying(20) NOT NULL,
    restartrequired boolean NOT NULL,
    commandcode character varying(20) NOT NULL,
    commandcodetype character varying(20) NOT NULL,
    requestpayload text,
    payload text
);


--
-- Name: commandrequests_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.commandrequests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: commandrequests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.commandrequests_id_seq OWNED BY public.commandrequests.id;


--
-- Name: commarecords; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commarecords (
    timeseconds bigint,
    devicename character varying,
    data text
);


--
-- Name: denewordindex; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.denewordindex (
    indexname character varying(200),
    identitystring text,
    data jsonb
);


--
-- Name: denome; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.denome (
    createdon timestamp without time zone,
    data jsonb
);


--
-- Name: devices_outbox; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.devices_outbox (
    id bigint NOT NULL,
    serialnumber character varying(20) NOT NULL,
    secondstime bigint NOT NULL,
    payload jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    sent_at timestamp with time zone,
    acked_at timestamp with time zone,
    outcome character varying(20)
);


--
-- Name: devices_outbox_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.devices_outbox_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: devices_outbox_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.devices_outbox_id_seq OWNED BY public.devices_outbox.id;


--
-- Name: lastorganismpulse; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lastorganismpulse (
    teleonomename character varying(500) NOT NULL,
    createdon timestamp without time zone,
    pulsetimemillis bigint,
    networkaddress inet,
    datastring text,
    data jsonb
);


--
-- Name: lifecycleevent; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lifecycleevent (
    eventtime timestamp without time zone,
    eventtimemillis bigint,
    eventtype character varying(500),
    eventvalue integer
);


--
-- Name: motherrememberedvalues; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.motherrememberedvalues (
    createdon timestamp without time zone,
    importedonmillis bigint,
    recordmillis bigint NOT NULL,
    label text NOT NULL,
    value double precision NOT NULL,
    unit character varying(20)
);


--
-- Name: mutationevent; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mutationevent (
    createdon timestamp without time zone,
    createdonmillis bigint,
    data jsonb
);


--
-- Name: networkdeviceactivity; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.networkdeviceactivity (
    scantimemillis bigint,
    scantimestring character varying(50),
    devicename character varying(100),
    deviceipaddress character varying(100),
    devicemacaddress character varying(100),
    whiteliststatus boolean,
    ispresent boolean,
    ismissing boolean,
    isnew boolean
);


--
-- Name: networkdevicewhitelist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.networkdevicewhitelist (
    devicename character varying(100),
    devicemacaddress character varying(100)
);


--
-- Name: organismpulse; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organismpulse (
    teleonomename character varying(500) NOT NULL,
    createdon timestamp without time zone,
    pulsetimemillis bigint,
    networkaddress inet,
    datastring text,
    data jsonb
)
WITH (autovacuum_vacuum_scale_factor='0.0', autovacuum_vacuum_threshold='5000', autovacuum_analyze_scale_factor='0.0', autovacuum_analyze_threshold='5000');


--
-- Name: pulse; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pulse (
    createdon timestamp without time zone,
    pulsetimemillis bigint,
    data jsonb
)
WITH (autovacuum_vacuum_scale_factor='0.0', autovacuum_vacuum_threshold='5000', autovacuum_analyze_scale_factor='0.0', autovacuum_analyze_threshold='5000');


--
-- Name: purposechaininfo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purposechaininfo (
    identitystring text,
    pulsetimemillis bigint,
    data jsonb
);


--
-- Name: remembereddenewords; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.remembereddenewords (
    "time" timestamp with time zone NOT NULL,
    timemillis bigint NOT NULL,
    teleonomename text NOT NULL,
    identitystring text NOT NULL,
    source text NOT NULL,
    value double precision,
    units text NOT NULL
);


--
-- Name: rememberedrecords; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rememberedrecords (
    importedonmillis bigint,
    importedontimestamp timestamp without time zone,
    recordmillis bigint,
    recordtimestamp timestamp without time zone,
    detination character varying(100),
    sourceteleonomename character varying(500),
    sourceteleonomeipaddress character varying(20),
    learnotherhistoryteleonomename character varying(500)
);


--
-- Name: teleonome; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.teleonome (
    name character varying(500) NOT NULL,
    status character varying(500) NOT NULL,
    operationmode character varying(500) NOT NULL,
    identity character varying(500) NOT NULL,
    lastpulsedate timestamp without time zone,
    networkname character varying(750),
    networkaddress inet
);


--
-- Name: telepathon; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telepathon (
    "time" timestamp with time zone NOT NULL,
    timeseconds bigint NOT NULL,
    telepathonname text NOT NULL,
    data jsonb
);


--
-- Name: telepathon_profile; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telepathon_profile (
    teleonome_name text NOT NULL,
    serial_number text NOT NULL,
    device_type text,
    pcb_boards text,
    battery_type text,
    battery_capacity_mah double precision,
    panel_watts double precision,
    profile_source text DEFAULT 'Default'::text NOT NULL,
    notes text,
    energy_recommendation text,
    energy_recommendation_status text,
    energy_recommendation_updated_epoch bigint
);


--
-- Name: telepathon_registry; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telepathon_registry (
    teleonome_name text NOT NULL,
    serial_number text NOT NULL,
    canonical_name text NOT NULL,
    device_type text,
    group_identifier text,
    latitude double precision,
    longitude double precision,
    first_seen_epoch bigint NOT NULL,
    last_seen_epoch bigint NOT NULL,
    last_seen_reported_name text,
    last_alert_status text
);


--
-- Name: telepathon_registry_official; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telepathon_registry_official (
    teleonome_name text NOT NULL,
    canonical_name text NOT NULL,
    device_type text NOT NULL,
    serial_number text NOT NULL,
    source text NOT NULL,
    decided_epoch bigint NOT NULL,
    last_seen_epoch bigint NOT NULL,
    last_alert_status text
);


--
-- Name: telepathon_registry_pending; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telepathon_registry_pending (
    teleonome_name text NOT NULL,
    reported_name text NOT NULL,
    device_type text NOT NULL,
    serial_number text NOT NULL,
    group_identifier text,
    latitude double precision,
    longitude double precision,
    first_seen_epoch bigint NOT NULL,
    last_seen_epoch bigint NOT NULL,
    occurrence_count integer DEFAULT 1 NOT NULL
);


--
-- Name: commandrequests id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commandrequests ALTER COLUMN id SET DEFAULT nextval('public.commandrequests_id_seq'::regclass);


--
-- Name: devices_outbox id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices_outbox ALTER COLUMN id SET DEFAULT nextval('public.devices_outbox_id_seq'::regclass);


--
-- Name: commandrequests commandrequests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commandrequests
    ADD CONSTRAINT commandrequests_pkey PRIMARY KEY (id);


--
-- Name: devices_outbox devices_outbox_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices_outbox
    ADD CONSTRAINT devices_outbox_pkey PRIMARY KEY (id);


--
-- Name: devices_outbox devices_outbox_serialnumber_secondstime_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices_outbox
    ADD CONSTRAINT devices_outbox_serialnumber_secondstime_key UNIQUE (serialnumber, secondstime);


--
-- Name: remembereddenewords pk_tbl_rememberedrecords; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.remembereddenewords
    ADD CONSTRAINT pk_tbl_rememberedrecords PRIMARY KEY (timemillis, teleonomename, identitystring);


--
-- Name: telepathon pk_tbl_telepathon; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telepathon
    ADD CONSTRAINT pk_tbl_telepathon PRIMARY KEY (timeseconds, telepathonname);


--
-- Name: telepathon_profile telepathon_profile_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telepathon_profile
    ADD CONSTRAINT telepathon_profile_pkey PRIMARY KEY (teleonome_name, serial_number);


--
-- Name: telepathon_registry_official telepathon_registry_official_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telepathon_registry_official
    ADD CONSTRAINT telepathon_registry_official_pkey PRIMARY KEY (teleonome_name, canonical_name, device_type);


--
-- Name: telepathon_registry_pending telepathon_registry_pending_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telepathon_registry_pending
    ADD CONSTRAINT telepathon_registry_pending_pkey PRIMARY KEY (teleonome_name, reported_name, device_type, serial_number);


--
-- Name: telepathon_registry telepathon_registry_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telepathon_registry
    ADD CONSTRAINT telepathon_registry_pkey PRIMARY KEY (teleonome_name, serial_number);


--
-- Name: createdon_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX createdon_index ON public.organismpulse USING btree (createdon);


--
-- Name: devices_outbox_pending; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX devices_outbox_pending ON public.devices_outbox USING btree (id) WHERE (acked_at IS NULL);


--
-- Name: teleonomename_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX teleonomename_index ON public.organismpulse USING btree (teleonomename);


--
-- Name: commandrequests commandrequestsupdate; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER commandrequestsupdate AFTER UPDATE ON public.commandrequests FOR EACH ROW EXECUTE FUNCTION public.commandupdatenotify();


--
-- PostgreSQL database dump complete
--


