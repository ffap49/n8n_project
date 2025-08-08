
--
-- PostgreSQL database dump
--

-- Dumped from database version 17.5
-- Dumped by pg_dump version 17.5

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
-- Name: insert_line_error_log(text, text, text, text, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.insert_line_error_log(p_error_message text, p_input_user_id text, p_input_message_type text, p_input_message_text text, p_input_raw_json text) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO line_error_logs (
    error_message,
    input_user_id,
    input_message_type,
    input_message_text,
    input_raw_json,
    created_at
  )
  VALUES (
    p_error_message,
    p_input_user_id,
    p_input_message_type,
    p_input_message_text,
    p_input_raw_json,
    CURRENT_TIMESTAMP
  );
END;
$$;


ALTER FUNCTION public.insert_line_error_log(p_error_message text, p_input_user_id text, p_input_message_type text, p_input_message_text text, p_input_raw_json text) OWNER TO postgres;

--
-- Name: insert_line_message_all_in_one_v2(text, text, text, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.insert_line_message_all_in_one_v2(p_line_user_id text, p_message_type text, p_message_text text, p_raw_json text) RETURNS json
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_user_id INT;
  v_message_id INT;
BEGIN
  -- ?岫?? user ID
  SELECT id INTO v_user_id
  FROM users
  WHERE line_user_id = p_line_user_id;

  IF v_user_id IS NULL THEN
    PERFORM insert_line_error_log(
      'User not found',
      p_line_user_id,
      p_message_type,
      p_message_text,
      p_raw_json
    );
    RETURN json_build_object(
      'success', false,
      'error', 'User not found',
      'status', 'skipped'
    );
  END IF;


  BEGIN
    INSERT INTO line_messages (user_id, message_type)
    VALUES (v_user_id, p_message_type)
    RETURNING id INTO v_message_id;

    INSERT INTO line_message_details (
      message_id, message_text, raw_json, created_at
    )
    VALUES (
      v_message_id, p_message_text, p_raw_json::jsonb, CURRENT_TIMESTAMP
    );

    RETURN json_build_object(
      'success', true,
      'message_id', v_message_id,
      'status', 'inserted'
    );

  EXCEPTION
    WHEN OTHERS THEN

      DELETE FROM line_messages WHERE id = v_message_id;


      PERFORM insert_line_error_log(
        'Failed to insert line_message_details: ' || SQLERRM,
        p_line_user_id,
        p_message_type,
        p_message_text,
        p_raw_json
      );

      RETURN json_build_object(
        'success', false,
        'error', 'Insert failed: ' || SQLERRM,
        'status', 'rolled_back'
      );
  END;

END;
$$;


ALTER FUNCTION public.insert_line_message_all_in_one_v2(p_line_user_id text, p_message_type text, p_message_text text, p_raw_json text) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: button_click_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.button_click_logs (
    id integer NOT NULL,
    user_id integer,
    button_label text,
    button_value text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.button_click_logs OWNER TO postgres;

--
-- Name: button_click_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.button_click_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.button_click_logs_id_seq OWNER TO postgres;

--
-- Name: button_click_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.button_click_logs_id_seq OWNED BY public.button_click_logs.id;


--
-- Name: line_error_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.line_error_logs (
    id integer NOT NULL,
    error_message text,
    error_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    input_user_id text,
    input_message_type text,
    input_message_text text,
    input_raw_json text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.line_error_logs OWNER TO postgres;

--
-- Name: line_error_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.line_error_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.line_error_logs_id_seq OWNER TO postgres;

--
-- Name: line_error_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.line_error_logs_id_seq OWNED BY public.line_error_logs.id;


--
-- Name: line_message_details; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.line_message_details (
    id integer NOT NULL,
    message_id integer,
    raw_json jsonb,
    message_text text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.line_message_details OWNER TO postgres;

--
-- Name: line_message_details_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.line_message_details_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.line_message_details_id_seq OWNER TO postgres;

--
-- Name: line_message_details_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.line_message_details_id_seq OWNED BY public.line_message_details.id;


--
-- Name: line_messages; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.line_messages (
    id integer NOT NULL,
    user_id integer,
    message_type character varying(20),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.line_messages OWNER TO postgres;

--
-- Name: line_messages_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.line_messages_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.line_messages_id_seq OWNER TO postgres;

--
-- Name: line_messages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.line_messages_id_seq OWNED BY public.line_messages.id;


--
-- Name: line_sessions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.line_sessions (
    id integer NOT NULL,
    user_id integer,
    session_start timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    session_end timestamp without time zone
);


ALTER TABLE public.line_sessions OWNER TO postgres;

--
-- Name: line_sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.line_sessions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.line_sessions_id_seq OWNER TO postgres;

--
-- Name: line_sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.line_sessions_id_seq OWNED BY public.line_sessions.id;


--
-- Name: message_tags; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.message_tags (
    id integer NOT NULL,
    message_id integer,
    tag text,
    confidence numeric,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.message_tags OWNER TO postgres;

--
-- Name: message_tags_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.message_tags_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.message_tags_id_seq OWNER TO postgres;

--
-- Name: message_tags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.message_tags_id_seq OWNED BY public.message_tags.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.line_users (
    id integer NOT NULL,
    line_user_id character varying(64) NOT NULL,
    display_name text,
    picture_url text,
    status_message text,
    phone_number character varying(20),
    id_number character varying(20),
    email text,
    password text,
    phone_verified boolean DEFAULT false,
    email_verified boolean DEFAULT false,
    id_verified boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    last_followed_at timestamp without time zone,
    lang text
);


ALTER TABLE public.line_users OWNER TO postgres;

--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.line_users_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.line_users_id_seq OWNER TO postgres;

--
-- Name: line_users_line_users_id_seq: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.line_users_id_seq OWNED BY public.line_users.id;


--
-- Name: button_click_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.button_click_logs ALTER COLUMN id SET DEFAULT nextval('public.button_click_logs_id_seq'::regclass);


--
-- Name: line_error_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_error_logs ALTER COLUMN id SET DEFAULT nextval('public.line_error_logs_id_seq'::regclass);


--
-- Name: line_message_details id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_message_details ALTER COLUMN id SET DEFAULT nextval('public.line_message_details_id_seq'::regclass);


--
-- Name: line_messages id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_messages ALTER COLUMN id SET DEFAULT nextval('public.line_messages_id_seq'::regclass);


--
-- Name: line_sessions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_sessions ALTER COLUMN id SET DEFAULT nextval('public.line_sessions_id_seq'::regclass);


--
-- Name: message_tags id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.message_tags ALTER COLUMN id SET DEFAULT nextval('public.message_tags_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Data for Name: button_click_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: line_message_details; Type: TABLE DATA; Schema: public; Owner: postgres
--




--
-- Name: button_click_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.button_click_logs_id_seq', 1, true);


--
-- Name: line_error_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.line_error_logs_id_seq', 12, true);


--
-- Name: line_message_details_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.line_message_details_id_seq', 8, true);


--
-- Name: line_messages_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.line_messages_id_seq', 15, true);


--
-- Name: line_sessions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.line_sessions_id_seq', 1, true);


--
-- Name: message_tags_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.message_tags_id_seq', 1, true);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.users_id_seq', 43, true);


--
-- Name: button_click_logs button_click_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.button_click_logs
    ADD CONSTRAINT button_click_logs_pkey PRIMARY KEY (id);


--
-- Name: line_error_logs line_error_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_error_logs
    ADD CONSTRAINT line_error_logs_pkey PRIMARY KEY (id);


--
-- Name: line_message_details line_message_details_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_message_details
    ADD CONSTRAINT line_message_details_pkey PRIMARY KEY (id);


--
-- Name: line_messages line_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_messages
    ADD CONSTRAINT line_messages_pkey PRIMARY KEY (id);


--
-- Name: line_sessions line_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_sessions
    ADD CONSTRAINT line_sessions_pkey PRIMARY KEY (id);


--
-- Name: message_tags message_tags_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.message_tags
    ADD CONSTRAINT message_tags_pkey PRIMARY KEY (id);


--
-- Name: users users_line_user_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_line_user_id_key UNIQUE (line_user_id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: idx_click_logs_label; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_click_logs_label ON public.button_click_logs USING btree (button_label);


--
-- Name: idx_click_logs_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_click_logs_user_id ON public.button_click_logs USING btree (user_id);


--
-- Name: idx_line_messages_type; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_line_messages_type ON public.line_messages USING btree (message_type);


--
-- Name: idx_line_messages_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_line_messages_user_id ON public.line_messages USING btree (user_id);


--
-- Name: idx_message_details_message_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_message_details_message_id ON public.line_message_details USING btree (message_id);


--
-- Name: idx_sessions_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sessions_user_id ON public.line_sessions USING btree (user_id);


--
-- Name: idx_tags_message_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_tags_message_id ON public.message_tags USING btree (message_id);


--
-- Name: idx_tags_tag; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_tags_tag ON public.message_tags USING btree (tag);


--
-- Name: idx_users_line_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_users_line_user_id ON public.users USING btree (line_user_id);


--
-- Name: button_click_logs button_click_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.button_click_logs
    ADD CONSTRAINT button_click_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: line_message_details line_message_details_message_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_message_details
    ADD CONSTRAINT line_message_details_message_id_fkey FOREIGN KEY (message_id) REFERENCES public.line_messages(id) ON DELETE CASCADE;


--
-- Name: line_messages line_messages_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_messages
    ADD CONSTRAINT line_messages_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: line_sessions line_sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.line_sessions
    ADD CONSTRAINT line_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: message_tags message_tags_message_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.message_tags
    ADD CONSTRAINT message_tags_message_id_fkey FOREIGN KEY (message_id) REFERENCES public.line_messages(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--




CREATE TABLE public.line_chat_metadata (
    -- 系統自動產生的序號，作為主鍵
    id SERIAL PRIMARY KEY,
    
    -- 您的 Line User ID
    line_user_id VARCHAR(255) NOT NULL,
    
    -- 來自 n8n 的完整原始 message JSON 物件
    message JSONB NOT NULL,
    
    -- 紀錄產生時間
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 為了未來方便您的 Batch 程式查詢，在 line_user_id 和時間上建立索引
CREATE INDEX idx_line_chat_metadata_line_user_id ON public.line_chat_metadata(line_user_id);


CREATE OR REPLACE FUNCTION copy_to_line_chat_metadata()
RETURNS TRIGGER AS $$
BEGIN
    -- 將 n8n 新增的紀錄中的 session_id 和 message 欄位
    -- 插入到我們新的 line_chat_metadata 表格中
    INSERT INTO public.line_chat_metadata (line_user_id, message)
    VALUES (NEW.session_id, NEW.message);
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


-- 先刪除可能存在的舊觸發器，確保設定乾淨
DROP TRIGGER IF EXISTS on_new_chat_message ON public.n8n_chat_histories;

-- 建立並綁定新的觸發器
CREATE TRIGGER on_new_chat_message
AFTER INSERT ON public.n8n_chat_histories
FOR EACH ROW
EXECUTE FUNCTION copy_to_line_chat_metadata();