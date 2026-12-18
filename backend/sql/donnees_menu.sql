--
-- PostgreSQL database dump
--

\restrict QhIVkDLyLUKnczJsOhClXKlMTiZei93XKQaypzE0RHpjntPttuCRjfL3GPsypAn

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
-- Data for Name: garnitures; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.garnitures (id, nom, prix) FROM stdin;
1	Champignons	1.500
3	Poivrons	1.500
4	Oignons	1.500
5	Mozzarella	1.500
6	Jambon de dinde	1.500
7	Poulet	1.500
8	Thon	1.500
2	Olives	1.500
\.


--
-- Data for Name: pizzas; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pizzas (id, nom, description, prix) FROM stdin;
1	Neptune	Thon et fromage	18.900
2	Margherita	Tomate et mozzarella	12.500
3	Pepperoni	Pepperoni et fromage	16.500
4	4 Fromages	Mélange de fromages	17.500
\.


--
-- Data for Name: tailles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.tailles (id, nom, supplement) FROM stdin;
1	Petite	-2.000
2	Moyenne	0.000
3	Grande	4.000
\.


--
-- Name: garnitures_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.garnitures_id_seq', 8, true);


--
-- Name: pizzas_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.pizzas_id_seq', 8, true);


--
-- Name: tailles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.tailles_id_seq', 3, true);


--
-- PostgreSQL database dump complete
--

\unrestrict QhIVkDLyLUKnczJsOhClXKlMTiZei93XKQaypzE0RHpjntPttuCRjfL3GPsypAn

