--
-- PostgreSQL database dump
--

\restrict w3cxAxxFk4T73piIPowS9xN5Y7f0HsQ8idnIH8ZC2XhHZCFMY8QGqT2RESJp9ig

-- Dumped from database version 17.12
-- Dumped by pg_dump version 17.12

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
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: commandes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commandes (
    id integer NOT NULL,
    utilisateur_id integer NOT NULL,
    date_commande timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    montant_total numeric(10,3) NOT NULL,
    statut character varying(30) DEFAULT 'Confirmee'::character varying,
    mode_reception character varying(10),
    adresse_livraison character varying(255),
    CONSTRAINT commandes_mode_reception_check CHECK (((mode_reception)::text = ANY ((ARRAY['LIVRAISON'::character varying, 'RETRAIT'::character varying])::text[]))),
    CONSTRAINT commandes_montant_total_check CHECK ((montant_total >= (0)::numeric))
);


--
-- Name: commandes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.commandes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: commandes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.commandes_id_seq OWNED BY public.commandes.id;


--
-- Name: details_commande; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.details_commande (
    id integer NOT NULL,
    commande_id integer NOT NULL,
    pizza_id integer NOT NULL,
    quantite integer NOT NULL,
    prix_unitaire numeric(10,3) NOT NULL,
    taille character varying(50),
    pate character varying(50),
    garnitures text,
    CONSTRAINT details_commande_prix_unitaire_check CHECK ((prix_unitaire >= (0)::numeric)),
    CONSTRAINT details_commande_quantite_check CHECK ((quantite > 0))
);


--
-- Name: details_commande_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.details_commande_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: details_commande_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.details_commande_id_seq OWNED BY public.details_commande.id;


--
-- Name: favoris; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.favoris (
    id integer NOT NULL,
    utilisateur_id integer NOT NULL,
    pizza_id integer NOT NULL
);


--
-- Name: favoris_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.favoris_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: favoris_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.favoris_id_seq OWNED BY public.favoris.id;


--
-- Name: garnitures; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.garnitures (
    id integer NOT NULL,
    nom character varying(50) NOT NULL,
    prix numeric(10,3) DEFAULT 1.500 NOT NULL
);


--
-- Name: garnitures_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.garnitures_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: garnitures_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.garnitures_id_seq OWNED BY public.garnitures.id;


--
-- Name: pizzas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pizzas (
    id integer NOT NULL,
    nom character varying(100) NOT NULL,
    description text,
    prix numeric(10,3) NOT NULL
);


--
-- Name: pizzas_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pizzas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pizzas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pizzas_id_seq OWNED BY public.pizzas.id;


--
-- Name: sauvegarde_emails; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sauvegarde_emails (
    id integer,
    email character varying(150)
);


--
-- Name: tailles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tailles (
    id integer NOT NULL,
    nom character varying(50) NOT NULL,
    supplement numeric(10,3) DEFAULT 0 NOT NULL
);


--
-- Name: tailles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tailles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tailles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tailles_id_seq OWNED BY public.tailles.id;


--
-- Name: utilisateurs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.utilisateurs (
    id integer NOT NULL,
    nom character varying(100) NOT NULL,
    prenom character varying(100) NOT NULL,
    username character varying(100) NOT NULL,
    telephone character varying(20),
    password_hash character varying(255) NOT NULL,
    role character varying(20) DEFAULT 'CLIENT'::character varying NOT NULL
);


--
-- Name: utilisateurs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.utilisateurs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: utilisateurs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.utilisateurs_id_seq OWNED BY public.utilisateurs.id;


--
-- Name: commandes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commandes ALTER COLUMN id SET DEFAULT nextval('public.commandes_id_seq'::regclass);


--
-- Name: details_commande id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.details_commande ALTER COLUMN id SET DEFAULT nextval('public.details_commande_id_seq'::regclass);


--
-- Name: favoris id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favoris ALTER COLUMN id SET DEFAULT nextval('public.favoris_id_seq'::regclass);


--
-- Name: garnitures id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.garnitures ALTER COLUMN id SET DEFAULT nextval('public.garnitures_id_seq'::regclass);


--
-- Name: pizzas id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pizzas ALTER COLUMN id SET DEFAULT nextval('public.pizzas_id_seq'::regclass);


--
-- Name: tailles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tailles ALTER COLUMN id SET DEFAULT nextval('public.tailles_id_seq'::regclass);


--
-- Name: utilisateurs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.utilisateurs ALTER COLUMN id SET DEFAULT nextval('public.utilisateurs_id_seq'::regclass);


--
-- Name: commandes commandes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commandes
    ADD CONSTRAINT commandes_pkey PRIMARY KEY (id);


--
-- Name: details_commande details_commande_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.details_commande
    ADD CONSTRAINT details_commande_pkey PRIMARY KEY (id);


--
-- Name: favoris favoris_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favoris
    ADD CONSTRAINT favoris_pkey PRIMARY KEY (id);


--
-- Name: favoris favoris_utilisateur_id_pizza_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favoris
    ADD CONSTRAINT favoris_utilisateur_id_pizza_id_key UNIQUE (utilisateur_id, pizza_id);


--
-- Name: garnitures garnitures_nom_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.garnitures
    ADD CONSTRAINT garnitures_nom_key UNIQUE (nom);


--
-- Name: garnitures garnitures_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.garnitures
    ADD CONSTRAINT garnitures_pkey PRIMARY KEY (id);


--
-- Name: pizzas pizzas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pizzas
    ADD CONSTRAINT pizzas_pkey PRIMARY KEY (id);


--
-- Name: tailles tailles_nom_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tailles
    ADD CONSTRAINT tailles_nom_key UNIQUE (nom);


--
-- Name: tailles tailles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tailles
    ADD CONSTRAINT tailles_pkey PRIMARY KEY (id);


--
-- Name: utilisateurs utilisateurs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.utilisateurs
    ADD CONSTRAINT utilisateurs_pkey PRIMARY KEY (id);


--
-- Name: utilisateurs utilisateurs_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.utilisateurs
    ADD CONSTRAINT utilisateurs_username_key UNIQUE (username);


--
-- Name: commandes commandes_utilisateur_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commandes
    ADD CONSTRAINT commandes_utilisateur_id_fkey FOREIGN KEY (utilisateur_id) REFERENCES public.utilisateurs(id);


--
-- Name: details_commande details_commande_commande_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.details_commande
    ADD CONSTRAINT details_commande_commande_id_fkey FOREIGN KEY (commande_id) REFERENCES public.commandes(id);


--
-- Name: details_commande details_commande_pizza_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.details_commande
    ADD CONSTRAINT details_commande_pizza_id_fkey FOREIGN KEY (pizza_id) REFERENCES public.pizzas(id);


--
-- Name: favoris favoris_pizza_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favoris
    ADD CONSTRAINT favoris_pizza_id_fkey FOREIGN KEY (pizza_id) REFERENCES public.pizzas(id);


--
-- Name: favoris favoris_utilisateur_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favoris
    ADD CONSTRAINT favoris_utilisateur_id_fkey FOREIGN KEY (utilisateur_id) REFERENCES public.utilisateurs(id);


--
-- PostgreSQL database dump complete
--

\unrestrict w3cxAxxFk4T73piIPowS9xN5Y7f0HsQ8idnIH8ZC2XhHZCFMY8QGqT2RESJp9ig

