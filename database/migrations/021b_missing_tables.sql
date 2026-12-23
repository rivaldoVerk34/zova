SET LOCAL check_function_bodies = false;
CREATE OR REPLACE FUNCTION public.calculate_trust_score(p_seller_id uuid)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
  DECLARE
    v_avg_rating NUMERIC;
    v_total_reviews INTEGER;
    v_delivery_rate NUMERIC;
    v_total_orders INTEGER;
    v_delivered INTEGER;
    v_score NUMERIC;
    v_badge VARCHAR;
  BEGIN
    SELECT 
      COALESCE(AVG(rating), 0),
      COUNT(*)
    INTO v_avg_rating, v_total_reviews
    FROM seller_reviews WHERE seller_id = p_seller_id;

    SELECT COUNT(*), COUNT(*) FILTER (WHERE status = 'delivered')
    INTO v_total_orders, v_delivered
    FROM orders WHERE seller_id = p_seller_id;

    v_delivery_rate := CASE WHEN v_total_orders > 0 THEN (v_delivered::NUMERIC / v_total_orders * 100) ELSE 0 END;

    -- Score = 40% rating + 40% delivery + 20% volume
    v_score := (v_avg_rating / 5 * 40) + (v_delivery_rate / 100 * 40) + (LEAST(v_total_reviews, 50) / 50 * 20);

    -- Badge
    v_badge := CASE
      WHEN v_score >= 90 AND v_total_reviews >= 50 THEN 'elite'
      WHEN v_score >= 80 AND v_total_reviews >= 20 THEN 'platinum'
      WHEN v_score >= 70 AND v_total_reviews >= 10 THEN 'gold'
      WHEN v_score >= 60 AND v_total_reviews >= 5  THEN 'silver'
      WHEN v_total_reviews >= 1 THEN 'bronze'
      ELSE 'new'
    END;

    INSERT INTO seller_trust_scores (seller_id, score, total_reviews, total_orders, delivered_orders, delivery_rate, badge, updated_at)
    VALUES (p_seller_id, v_score, v_total_reviews, v_total_orders, v_delivered, v_delivery_rate, v_badge, NOW())
    ON CONFLICT (seller_id) DO UPDATE SET
      score = v_score, total_reviews = v_total_reviews,
      total_orders = v_total_orders, delivered_orders = v_delivered,
      delivery_rate = v_delivery_rate, badge = v_badge, updated_at = NOW();
  END;
  $function$
;
CREATE OR REPLACE FUNCTION public.generate_referral_code(p_username character varying)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
  DECLARE v_code VARCHAR; v_exists BOOLEAN;
  BEGIN
    LOOP
      v_code := UPPER(LEFT(p_username, 4)) || LPAD(FLOOR(RANDOM() * 9999)::TEXT, 4, '0');
      SELECT EXISTS(SELECT 1 FROM ambassador_stats WHERE referral_code = v_code) INTO v_exists;
      EXIT WHEN NOT v_exists;
    END LOOP;
    RETURN v_code;
  END;
  $function$
;
CREATE OR REPLACE FUNCTION public.trigger_update_trust_score()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
  BEGIN PERFORM calculate_trust_score(NEW.seller_id); RETURN NEW; END;
  $function$
;
CREATE OR REPLACE FUNCTION public.update_ambassador_tier(p_user_id uuid)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
  DECLARE v_referrals INTEGER; v_commission NUMERIC; v_tier VARCHAR; v_rate NUMERIC;
  BEGIN
    SELECT total_referrals, total_commission INTO v_referrals, v_commission
    FROM ambassador_stats WHERE user_id = p_user_id;
    IF v_referrals >= 100 OR v_commission >= 1000 THEN v_tier := 'elite'; v_rate := 15.00;
    ELSIF v_referrals >= 50 OR v_commission >= 500 THEN v_tier := 'gold'; v_rate := 12.00;
    ELSIF v_referrals >= 20 OR v_commission >= 200 THEN v_tier := 'silver'; v_rate := 10.00;
    ELSIF v_referrals >= 5 OR v_commission >= 50 THEN v_tier := 'bronze'; v_rate := 7.00;
    ELSE v_tier := 'starter'; v_rate := 5.00;
    END IF;
    UPDATE ambassador_stats SET tier = v_tier, commission_rate = v_rate, updated_at = NOW()
    WHERE user_id = p_user_id;
  END;
  $function$
;







CREATE TABLE public.ambassador_commissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ambassador_id uuid NOT NULL,
    referred_user_id uuid NOT NULL,
    order_id uuid,
    order_amount numeric(10,2) NOT NULL,
    commission_rate numeric(4,2) NOT NULL,
    commission_amount numeric(10,2) NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT ambassador_commissions_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'paid'::character varying, 'cancelled'::character varying])::text[])))
);



CREATE TABLE public.ambassador_stats (
    user_id uuid NOT NULL,
    referral_code character varying(20) NOT NULL,
    total_referrals integer DEFAULT 0,
    active_referrals integer DEFAULT 0,
    total_commission numeric(10,2) DEFAULT 0,
    pending_commission numeric(10,2) DEFAULT 0,
    tier character varying(20) DEFAULT 'starter'::character varying,
    commission_rate numeric(4,2) DEFAULT 5.00,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT ambassador_stats_tier_check CHECK (((tier)::text = ANY ((ARRAY['starter'::character varying, 'bronze'::character varying, 'silver'::character varying, 'gold'::character varying, 'elite'::character varying])::text[])))
);



CREATE TABLE public.auctions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    seller_id uuid NOT NULL,
    product_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    starting_price numeric(10,2) NOT NULL,
    current_price numeric(10,2) NOT NULL,
    min_increment numeric(10,2) DEFAULT 1.00,
    reserve_price numeric(10,2),
    winner_id uuid,
    winner_username character varying(100),
    bid_count integer DEFAULT 0,
    starts_at timestamp with time zone DEFAULT now() NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT auctions_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'active'::character varying, 'ended'::character varying, 'cancelled'::character varying])::text[])))
);



CREATE TABLE public.charities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(200) NOT NULL,
    description text,
    category character varying(50),
    image_url text,
    cover_url text,
    country character varying(100) DEFAULT 'Bénin'::character varying,
    city character varying(100),
    contact_phone character varying(30),
    contact_email character varying(200),
    mobile_money_number character varying(30),
    mobile_money_provider character varying(20),
    total_raised numeric(12,2) DEFAULT 0,
    donor_count integer DEFAULT 0,
    goal_amount numeric(12,2),
    is_verified boolean DEFAULT false,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT charities_category_check CHECK (((category)::text = ANY ((ARRAY['education'::character varying, 'health'::character varying, 'environment'::character varying, 'orphanage'::character varying, 'poverty'::character varying, 'disaster'::character varying, 'other'::character varying])::text[]))),
    CONSTRAINT charities_mobile_money_provider_check CHECK (((mobile_money_provider)::text = ANY ((ARRAY['mtn'::character varying, 'orange'::character varying, 'wave'::character varying, 'moov'::character varying])::text[])))
);



CREATE TABLE public.charity_updates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    charity_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    content text NOT NULL,
    image_url text,
    amount_used numeric(10,2) DEFAULT 0,
    created_at timestamp with time zone DEFAULT now()
);



CREATE TABLE public.conversations (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    participant1 uuid NOT NULL,
    participant2 uuid NOT NULL,
    last_message text,
    last_message_at timestamp with time zone,
    unread_count1 integer DEFAULT 0 NOT NULL,
    unread_count2 integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);



CREATE TABLE public.donations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    charity_id uuid NOT NULL,
    donor_id uuid,
    amount numeric(10,2) NOT NULL,
    currency character varying(10) DEFAULT 'XOF'::character varying,
    payment_method character varying(20),
    message text,
    is_anonymous boolean DEFAULT false,
    status character varying(20) DEFAULT 'completed'::character varying,
    transaction_ref character varying(100),
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT donations_payment_method_check CHECK (((payment_method)::text = ANY ((ARRAY['mtn'::character varying, 'orange'::character varying, 'wave'::character varying, 'card'::character varying, 'anonymous'::character varying])::text[]))),
    CONSTRAINT donations_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'completed'::character varying, 'failed'::character varying, 'refunded'::character varying])::text[])))
);



CREATE TABLE public.flash_sales (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    seller_id uuid NOT NULL,
    product_id uuid NOT NULL,
    original_price numeric(10,2) NOT NULL,
    sale_price numeric(10,2) NOT NULL,
    discount_percent integer NOT NULL,
    stock_limit integer DEFAULT 100,
    sold_count integer DEFAULT 0,
    starts_at timestamp with time zone DEFAULT now() NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now()
);



CREATE TABLE public.group_order_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_order_id uuid NOT NULL,
    user_id uuid NOT NULL,
    amount numeric(10,2) NOT NULL,
    payment_method character varying(20),
    status character varying(20) DEFAULT 'pending'::character varying,
    transaction_ref character varying(100),
    paid_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT group_order_members_payment_method_check CHECK (((payment_method)::text = ANY ((ARRAY['mtn'::character varying, 'orange'::character varying, 'wave'::character varying, 'card'::character varying])::text[]))),
    CONSTRAINT group_order_members_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'paid'::character varying, 'refunded'::character varying])::text[])))
);



CREATE TABLE public.group_orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    variant_id uuid,
    organizer_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    total_amount numeric(10,2) NOT NULL,
    target_members integer DEFAULT 2 NOT NULL,
    current_members integer DEFAULT 1,
    amount_per_member numeric(10,2) NOT NULL,
    amount_collected numeric(10,2) DEFAULT 0,
    currency character varying(10) DEFAULT 'XOF'::character varying,
    status character varying(20) DEFAULT 'open'::character varying,
    expires_at timestamp with time zone NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT group_orders_status_check CHECK (((status)::text = ANY ((ARRAY['open'::character varying, 'funded'::character varying, 'completed'::character varying, 'cancelled'::character varying, 'expired'::character varying])::text[])))
);



CREATE TABLE public.impact_metrics (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    metric_date date DEFAULT CURRENT_DATE NOT NULL,
    total_users integer DEFAULT 0,
    active_creators integer DEFAULT 0,
    total_videos integer DEFAULT 0,
    total_orders integer DEFAULT 0,
    total_gmv numeric(15,2) DEFAULT 0,
    total_donations numeric(15,2) DEFAULT 0,
    mobile_money_volume numeric(15,2) DEFAULT 0,
    jobs_created integer DEFAULT 0,
    countries_reached integer DEFAULT 0,
    women_entrepreneurs integer DEFAULT 0,
    youth_entrepreneurs integer DEFAULT 0,
    created_at timestamp with time zone DEFAULT now()
);



CREATE TABLE public.messages (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    conversation_id uuid NOT NULL,
    sender_id uuid NOT NULL,
    content text NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    voice_note_url text,
    voice_duration_ms integer,
    voice_waveform jsonb
);



CREATE TABLE public.referrals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    referrer_id uuid NOT NULL,
    referred_id uuid NOT NULL,
    referral_code character varying(20) NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying,
    commission_earned numeric(10,2) DEFAULT 0,
    created_at timestamp with time zone DEFAULT now(),
    activated_at timestamp with time zone,
    CONSTRAINT referrals_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'active'::character varying, 'rewarded'::character varying])::text[])))
);



CREATE TABLE public.seller_reviews (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    seller_id uuid NOT NULL,
    buyer_id uuid NOT NULL,
    order_id uuid,
    rating integer NOT NULL,
    comment text,
    delivery_rating integer,
    product_quality integer,
    communication integer,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT seller_reviews_communication_check CHECK (((communication >= 1) AND (communication <= 5))),
    CONSTRAINT seller_reviews_delivery_rating_check CHECK (((delivery_rating >= 1) AND (delivery_rating <= 5))),
    CONSTRAINT seller_reviews_product_quality_check CHECK (((product_quality >= 1) AND (product_quality <= 5))),
    CONSTRAINT seller_reviews_rating_check CHECK (((rating >= 1) AND (rating <= 5)))
);



CREATE TABLE public.seller_trust_scores (
    seller_id uuid NOT NULL,
    score numeric(4,1) DEFAULT 0,
    total_reviews integer DEFAULT 0,
    total_orders integer DEFAULT 0,
    delivered_orders integer DEFAULT 0,
    delivery_rate numeric(5,2) DEFAULT 0,
    avg_delivery_days numeric(4,1) DEFAULT 0,
    response_rate numeric(5,2) DEFAULT 0,
    badge character varying(20) DEFAULT 'new'::character varying,
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT seller_trust_scores_badge_check CHECK (((badge)::text = ANY ((ARRAY['new'::character varying, 'bronze'::character varying, 'silver'::character varying, 'gold'::character varying, 'platinum'::character varying, 'elite'::character varying])::text[])))
);



CREATE TABLE public.standalone_auction_bids (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    auction_id uuid NOT NULL,
    bidder_id uuid NOT NULL,
    bidder_username character varying(100) NOT NULL,
    amount numeric(12,2) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);



ALTER TABLE ONLY public.ambassador_commissions
    ADD CONSTRAINT ambassador_commissions_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.ambassador_stats
    ADD CONSTRAINT ambassador_stats_pkey PRIMARY KEY (user_id);



ALTER TABLE ONLY public.ambassador_stats
    ADD CONSTRAINT ambassador_stats_referral_code_key UNIQUE (referral_code);



ALTER TABLE ONLY public.auctions
    ADD CONSTRAINT auctions_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.charities
    ADD CONSTRAINT charities_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.charity_updates
    ADD CONSTRAINT charity_updates_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_participant1_participant2_key UNIQUE (participant1, participant2);



ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.donations
    ADD CONSTRAINT donations_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.flash_sales
    ADD CONSTRAINT flash_sales_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.group_order_members
    ADD CONSTRAINT group_order_members_group_order_id_user_id_key UNIQUE (group_order_id, user_id);



ALTER TABLE ONLY public.group_order_members
    ADD CONSTRAINT group_order_members_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.group_orders
    ADD CONSTRAINT group_orders_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.impact_metrics
    ADD CONSTRAINT impact_metrics_metric_date_key UNIQUE (metric_date);



ALTER TABLE ONLY public.impact_metrics
    ADD CONSTRAINT impact_metrics_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.referrals
    ADD CONSTRAINT referrals_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.referrals
    ADD CONSTRAINT referrals_referred_id_key UNIQUE (referred_id);



ALTER TABLE ONLY public.seller_reviews
    ADD CONSTRAINT seller_reviews_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.seller_reviews
    ADD CONSTRAINT seller_reviews_seller_id_buyer_id_order_id_key UNIQUE (seller_id, buyer_id, order_id);



ALTER TABLE ONLY public.seller_trust_scores
    ADD CONSTRAINT seller_trust_scores_pkey PRIMARY KEY (seller_id);



ALTER TABLE ONLY public.standalone_auction_bids
    ADD CONSTRAINT standalone_auction_bids_pkey PRIMARY KEY (id);



CREATE INDEX conversations_p1 ON public.conversations USING btree (participant1);



CREATE INDEX conversations_p2 ON public.conversations USING btree (participant2);



CREATE INDEX idx_donations_completed ON public.donations USING btree (status) WHERE ((status)::text = 'completed'::text);



CREATE INDEX idx_standalone_auction_bids_auction ON public.standalone_auction_bids USING btree (auction_id, amount DESC);



CREATE INDEX messages_conversation ON public.messages USING btree (conversation_id, created_at DESC);






CREATE TRIGGER trust_score_update AFTER INSERT OR UPDATE ON public.seller_reviews FOR EACH ROW EXECUTE FUNCTION public.trigger_update_trust_score();



ALTER TABLE ONLY public.ambassador_commissions
    ADD CONSTRAINT ambassador_commissions_ambassador_id_fkey FOREIGN KEY (ambassador_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.ambassador_commissions
    ADD CONSTRAINT ambassador_commissions_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE SET NULL;



ALTER TABLE ONLY public.ambassador_commissions
    ADD CONSTRAINT ambassador_commissions_referred_user_id_fkey FOREIGN KEY (referred_user_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.ambassador_stats
    ADD CONSTRAINT ambassador_stats_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.auctions
    ADD CONSTRAINT auctions_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.auctions
    ADD CONSTRAINT auctions_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.auctions
    ADD CONSTRAINT auctions_winner_id_fkey FOREIGN KEY (winner_id) REFERENCES public.users(id);



ALTER TABLE ONLY public.charity_updates
    ADD CONSTRAINT charity_updates_charity_id_fkey FOREIGN KEY (charity_id) REFERENCES public.charities(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_participant1_fkey FOREIGN KEY (participant1) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_participant2_fkey FOREIGN KEY (participant2) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.donations
    ADD CONSTRAINT donations_charity_id_fkey FOREIGN KEY (charity_id) REFERENCES public.charities(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.donations
    ADD CONSTRAINT donations_donor_id_fkey FOREIGN KEY (donor_id) REFERENCES public.users(id) ON DELETE SET NULL;



ALTER TABLE ONLY public.flash_sales
    ADD CONSTRAINT flash_sales_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.flash_sales
    ADD CONSTRAINT flash_sales_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.group_order_members
    ADD CONSTRAINT group_order_members_group_order_id_fkey FOREIGN KEY (group_order_id) REFERENCES public.group_orders(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.group_order_members
    ADD CONSTRAINT group_order_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.group_orders
    ADD CONSTRAINT group_orders_organizer_id_fkey FOREIGN KEY (organizer_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.group_orders
    ADD CONSTRAINT group_orders_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.group_orders
    ADD CONSTRAINT group_orders_variant_id_fkey FOREIGN KEY (variant_id) REFERENCES public.product_variants(id) ON DELETE SET NULL;



ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.referrals
    ADD CONSTRAINT referrals_referred_id_fkey FOREIGN KEY (referred_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.referrals
    ADD CONSTRAINT referrals_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.seller_reviews
    ADD CONSTRAINT seller_reviews_buyer_id_fkey FOREIGN KEY (buyer_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.seller_reviews
    ADD CONSTRAINT seller_reviews_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE SET NULL;



ALTER TABLE ONLY public.seller_reviews
    ADD CONSTRAINT seller_reviews_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.seller_trust_scores
    ADD CONSTRAINT seller_trust_scores_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.users(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.standalone_auction_bids
    ADD CONSTRAINT standalone_auction_bids_auction_id_fkey FOREIGN KEY (auction_id) REFERENCES public.auctions(id) ON DELETE CASCADE;



ALTER TABLE ONLY public.standalone_auction_bids
    ADD CONSTRAINT standalone_auction_bids_bidder_id_fkey FOREIGN KEY (bidder_id) REFERENCES public.users(id) ON DELETE CASCADE;




