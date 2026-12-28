BEGIN;

--
-- CREATE VECTOR EXTENSION IF AVAILABLE
--
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_available_extensions WHERE name = 'vector') THEN
    EXECUTE 'CREATE EXTENSION IF NOT EXISTS vector';
  ELSE
    RAISE EXCEPTION 'Required extension "vector" is not available on this instance. Please install pgvector. For instructions, see https://docs.serverpod.dev/upgrading/upgrade-to-pgvector.';
  END IF;
END
$$;

--
-- Class ActivityDay as table activity_day
--
CREATE TABLE "activity_day" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "day" timestamp without time zone NOT NULL,
    "sign_ups" bigint NOT NULL,
    "listings" bigint NOT NULL,
    "messages" bigint NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "activity_day_college_day_idx" ON "activity_day" USING btree ("college_id", "day");

--
-- Class AdminAudit as table admin_audit
--
CREATE TABLE "admin_audit" (
    "id" bigserial PRIMARY KEY,
    "actor_id" bigint NOT NULL,
    "actor_name" text NOT NULL,
    "action" text NOT NULL,
    "target_kind" text,
    "target_id" bigint,
    "college_id" bigint,
    "detail" text,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "admin_audit_created_idx" ON "admin_audit" USING btree ("created_at");

--
-- Class AgentAudit as table agent_audit
--
CREATE TABLE "agent_audit" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "agent_connection_id" bigint NOT NULL,
    "tool" text NOT NULL,
    "target_kind" text,
    "target_id" bigint,
    "outcome" text NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "agent_audit_student_idx" ON "agent_audit" USING btree ("student_id", "created_at");
CREATE INDEX "agent_audit_agent_connection_id_idx" ON "agent_audit" USING btree ("agent_connection_id");

--
-- Class AgentConnection as table agent_connection
--
CREATE TABLE "agent_connection" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "agent_client_id" text NOT NULL,
    "agent_name" text NOT NULL,
    "scopes" json NOT NULL,
    "last_used_at" timestamp without time zone,
    "revoked_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "agent_connection_student_idx" ON "agent_connection" USING btree ("student_id", "revoked_at");

--
-- Class AnswerCheck as table answer_check
--
CREATE TABLE "answer_check" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "college_id" bigint NOT NULL,
    "wants_kind" text,
    "words" json NOT NULL,
    "listing_ids" json NOT NULL,
    "service_ids" json NOT NULL,
    "choice" text,
    "choice_target_kind" text,
    "choice_target_id" bigint,
    "choice_at" timestamp without time zone,
    "post_id" bigint,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "engine" text,
    "bar" double precision,
    "listing_scores" json,
    "service_scores" json,
    "category_id" bigint
);

-- Indexes
CREATE INDEX "answer_check_student_id_idx" ON "answer_check" USING btree ("student_id");
CREATE INDEX "answer_check_college_id_idx" ON "answer_check" USING btree ("college_id");
CREATE INDEX "answer_check_post_id_idx" ON "answer_check" USING btree ("post_id");

--
-- Class Auction as table auction
--
CREATE TABLE "auction" (
    "id" bigserial PRIMARY KEY,
    "listing_id" bigint NOT NULL,
    "starting_price_cents" bigint NOT NULL,
    "min_increment_cents" bigint NOT NULL,
    "ends_at" timestamp without time zone NOT NULL,
    "status" text NOT NULL DEFAULT 'open'::text,
    "current_bid_cents" bigint,
    "leader_id" bigint,
    "last_bid_seq" bigint NOT NULL DEFAULT 0,
    "winner_id" bigint,
    "closed_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "auction_listing_id_idx" ON "auction" USING btree ("listing_id");
CREATE INDEX "auction_closing_sweep_idx" ON "auction" USING btree ("status", "ends_at");
CREATE INDEX "auction_leader_id_idx" ON "auction" USING btree ("leader_id");
CREATE INDEX "auction_winner_id_idx" ON "auction" USING btree ("winner_id");

--
-- Class AuctionBidGrant as table auction_bid_grant
--
CREATE TABLE "auction_bid_grant" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "agent_connection_id" bigint NOT NULL,
    "auction_id" bigint NOT NULL,
    "max_amount_cents" bigint NOT NULL,
    "expires_at" timestamp without time zone NOT NULL,
    "revoked_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "auction_bid_grant_agent_auction_idx" ON "auction_bid_grant" USING btree ("agent_connection_id", "auction_id");
CREATE INDEX "auction_bid_grant_student_id_idx" ON "auction_bid_grant" USING btree ("student_id");
CREATE INDEX "auction_bid_grant_auction_id_idx" ON "auction_bid_grant" USING btree ("auction_id");

--
-- Class AuctionFollow as table auction_follow
--
CREATE TABLE "auction_follow" (
    "id" bigserial PRIMARY KEY,
    "auction_id" bigint NOT NULL,
    "student_id" bigint NOT NULL,
    "source" text NOT NULL,
    "notify" boolean NOT NULL DEFAULT true,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "auction_follow_pair_idx" ON "auction_follow" USING btree ("auction_id", "student_id");
CREATE INDEX "auction_follow_student_id_idx" ON "auction_follow" USING btree ("student_id");

--
-- Class Bid as table bid
--
CREATE TABLE "bid" (
    "id" bigserial PRIMARY KEY,
    "auction_id" bigint NOT NULL,
    "bidder_id" bigint NOT NULL,
    "amount_cents" bigint NOT NULL,
    "seq" bigint NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "bid_auction_seq_idx" ON "bid" USING btree ("auction_id", "seq");
CREATE INDEX "bid_bidder_id_idx" ON "bid" USING btree ("bidder_id");

--
-- Class BidRequest as table bid_request
--
CREATE TABLE "bid_request" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "agent_connection_id" bigint NOT NULL,
    "auction_id" bigint NOT NULL,
    "amount_cents" bigint NOT NULL,
    "status" text NOT NULL DEFAULT 'pending'::text,
    "expires_at" timestamp without time zone NOT NULL,
    "decided_at" timestamp without time zone,
    "outcome_reason" text,
    "bid_id" bigint,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "bid_request_student_status_idx" ON "bid_request" USING btree ("student_id", "status");
CREATE INDEX "bid_request_expiry_idx" ON "bid_request" USING btree ("status", "expires_at");
CREATE INDEX "bid_request_agent_connection_id_idx" ON "bid_request" USING btree ("agent_connection_id");
CREATE INDEX "bid_request_auction_id_idx" ON "bid_request" USING btree ("auction_id");
CREATE INDEX "bid_request_bid_id_idx" ON "bid_request" USING btree ("bid_id");

--
-- Class Bookmark as table bookmark
--
CREATE TABLE "bookmark" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "target_kind" text NOT NULL,
    "target_id" bigint NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "bookmark_student_target_idx" ON "bookmark" USING btree ("student_id", "target_kind", "target_id");
CREATE INDEX "bookmark_target_idx" ON "bookmark" USING btree ("target_kind", "target_id");

--
-- Class BountyClaim as table bounty_claim
--
CREATE TABLE "bounty_claim" (
    "id" bigserial PRIMARY KEY,
    "post_id" bigint NOT NULL,
    "claimant_id" bigint NOT NULL,
    "message_id" bigint NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "bounty_claim_post_claimant_idx" ON "bounty_claim" USING btree ("post_id", "claimant_id");
CREATE UNIQUE INDEX "bounty_claim_message_id_idx" ON "bounty_claim" USING btree ("message_id");
CREATE INDEX "bounty_claim_claimant_id_idx" ON "bounty_claim" USING btree ("claimant_id");

--
-- Class Category as table category
--
CREATE TABLE "category" (
    "id" bigserial PRIMARY KEY,
    "parent_id" bigint,
    "kind" text NOT NULL,
    "slug" text NOT NULL,
    "name" text NOT NULL,
    "sort_order" bigint NOT NULL,
    "free_only" boolean NOT NULL DEFAULT false,
    "retired_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "category_slug_idx" ON "category" USING btree ("slug");
CREATE UNIQUE INDEX "category_parent_name_idx" ON "category" USING btree ("parent_id", "name");

--
-- Class College as table college
--
CREATE TABLE "college" (
    "id" bigserial PRIMARY KEY,
    "name" text NOT NULL,
    "short_name" text NOT NULL,
    "email_domains" json NOT NULL,
    "is_demo" boolean NOT NULL DEFAULT false,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "college_short_name_idx" ON "college" USING btree ("short_name");

--
-- Class Conversation as table conversation
--
CREATE TABLE "conversation" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "context_kind" text NOT NULL,
    "context_id" bigint NOT NULL,
    "last_message_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "conversation_context_idx" ON "conversation" USING btree ("context_kind", "context_id");
CREATE INDEX "conversation_college_id_idx" ON "conversation" USING btree ("college_id");

--
-- Class ConversationParticipant as table conversation_participant
--
CREATE TABLE "conversation_participant" (
    "id" bigserial PRIMARY KEY,
    "conversation_id" bigint NOT NULL,
    "student_id" bigint NOT NULL,
    "pinned_at" timestamp without time zone,
    "hidden_before_message_id" bigint,
    "last_read_message_id" bigint,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "conversation_participant_pair_idx" ON "conversation_participant" USING btree ("conversation_id", "student_id");
CREATE INDEX "conversation_participant_chats_idx" ON "conversation_participant" USING btree ("student_id", "pinned_at");

--
-- Class Embedding as table embedding
--
CREATE TABLE "embedding" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "kind" text NOT NULL,
    "target_id" bigint NOT NULL,
    "model" text NOT NULL,
    "embedding" vector(768) NOT NULL,
    "fingerprint" text NOT NULL,
    "embedded_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "alert_checked_at" timestamp without time zone
);

-- Indexes
CREATE UNIQUE INDEX "embedding_target_idx" ON "embedding" USING btree ("kind", "target_id");
CREATE INDEX "embedding_college_kind_idx" ON "embedding" USING btree ("college_id", "kind");

--
-- Class IdempotencyRecord as table idempotency_record
--
CREATE TABLE "idempotency_record" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "operation" text NOT NULL,
    "request_id" text NOT NULL,
    "result" text NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "idempotency_record_key_idx" ON "idempotency_record" USING btree ("student_id", "operation", "request_id");
CREATE INDEX "idempotency_record_created_at_idx" ON "idempotency_record" USING btree ("created_at");

--
-- Class Listing as table listing
--
CREATE TABLE "listing" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "seller_id" bigint NOT NULL,
    "category_id" bigint NOT NULL,
    "title" text NOT NULL,
    "description" text NOT NULL,
    "condition" text NOT NULL,
    "sale_format" text NOT NULL,
    "price_cents" bigint,
    "status" text NOT NULL DEFAULT 'available'::text,
    "unlisted_at" timestamp without time zone,
    "delete_after" timestamp without time zone,
    "updated_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "sold_to_id" bigint,
    "sale_outcome" text,
    "sale_marked_at" timestamp without time zone,
    "sale_via_post_id" bigint,
    "majors" json
);

-- Indexes
CREATE INDEX "listing_browse_idx" ON "listing" USING btree ("college_id", "status", "category_id", "created_at");
CREATE INDEX "listing_seller_id_idx" ON "listing" USING btree ("seller_id");
CREATE INDEX "listing_category_id_idx" ON "listing" USING btree ("category_id");
CREATE INDEX "listing_delete_after_idx" ON "listing" USING btree ("delete_after");
CREATE INDEX "listing_sold_to_idx" ON "listing" USING btree ("sold_to_id");

--
-- Class ListingView as table listing_view
--
CREATE TABLE "listing_view" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "listing_id" bigint NOT NULL,
    "viewed_on" timestamp without time zone NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "listing_view_day_idx" ON "listing_view" USING btree ("student_id", "listing_id", "viewed_on");
CREATE INDEX "listing_view_listing_id_idx" ON "listing_view" USING btree ("listing_id");

--
-- Class LookingForPost as table looking_for_post
--
CREATE TABLE "looking_for_post" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "requester_id" bigint NOT NULL,
    "category_id" bigint NOT NULL,
    "title" text NOT NULL,
    "details" text NOT NULL,
    "budget_cents" bigint,
    "status" text NOT NULL DEFAULT 'open'::text,
    "expires_at" timestamp without time zone NOT NULL,
    "settled_claimant_id" bigint,
    "settled_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "looking_for_post_board_idx" ON "looking_for_post" USING btree ("college_id", "status", "category_id", "created_at");
CREATE INDEX "looking_for_post_expiry_idx" ON "looking_for_post" USING btree ("status", "expires_at");
CREATE INDEX "looking_for_post_requester_id_idx" ON "looking_for_post" USING btree ("requester_id");
CREATE INDEX "looking_for_post_category_id_idx" ON "looking_for_post" USING btree ("category_id");
CREATE INDEX "looking_for_post_settled_claimant_id_idx" ON "looking_for_post" USING btree ("settled_claimant_id");

--
-- Class LookingForView as table looking_for_view
--
CREATE TABLE "looking_for_view" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "post_id" bigint NOT NULL,
    "viewed_on" timestamp without time zone NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "looking_for_view_day_idx" ON "looking_for_view" USING btree ("student_id", "post_id", "viewed_on");
CREATE INDEX "looking_for_view_post_id_idx" ON "looking_for_view" USING btree ("post_id");

--
-- Class Major as table major
--
CREATE TABLE "major" (
    "id" bigserial PRIMARY KEY,
    "name" text NOT NULL,
    "former_names" json NOT NULL,
    "sort_order" bigint NOT NULL,
    "retired_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "major_name_idx" ON "major" USING btree ("name");

--
-- Class MatchAlert as table match_alert
--
CREATE TABLE "match_alert" (
    "id" bigserial PRIMARY KEY,
    "post_id" bigint NOT NULL,
    "recipient_id" bigint NOT NULL,
    "target_kind" text NOT NULL,
    "target_id" bigint NOT NULL,
    "notification_id" bigint,
    "score" double precision NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "match_alert_pair_idx" ON "match_alert" USING btree ("post_id", "target_kind", "target_id");
CREATE INDEX "match_alert_recipient_idx" ON "match_alert" USING btree ("recipient_id", "created_at");
CREATE INDEX "match_alert_notification_idx" ON "match_alert" USING btree ("notification_id");

--
-- Class MealAsk as table meal_ask
--
CREATE TABLE "meal_ask" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "asker_id" bigint NOT NULL,
    "meal_type" text NOT NULL,
    "day" text NOT NULL,
    "release_at" timestamp without time zone NOT NULL,
    "dish_id" bigint,
    "dish_name" text,
    "note" text,
    "status" text NOT NULL DEFAULT 'open'::text,
    "offer_id" bigint,
    "closed_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "meal_ask_today_idx" ON "meal_ask" USING btree ("college_id", "day", "status");
CREATE INDEX "meal_ask_asker_idx" ON "meal_ask" USING btree ("asker_id", "day");

--
-- Class MealDish as table meal_dish
--
CREATE TABLE "meal_dish" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "meal_type" text NOT NULL,
    "name" text NOT NULL,
    "weekdays" json NOT NULL,
    "active" boolean NOT NULL DEFAULT true,
    "sort_order" bigint NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "meal_dish_menu_idx" ON "meal_dish" USING btree ("college_id", "meal_type", "sort_order");
CREATE UNIQUE INDEX "meal_dish_name_idx" ON "meal_dish" USING btree ("college_id", "meal_type", "name");

--
-- Class MealOffer as table meal_offer
--
CREATE TABLE "meal_offer" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "giver_id" bigint NOT NULL,
    "meal_type" text NOT NULL,
    "day" text NOT NULL,
    "release_at" timestamp without time zone NOT NULL,
    "status" text NOT NULL DEFAULT 'open'::text,
    "claimer_id" bigint,
    "claimed_at" timestamp without time zone,
    "conversation_id" bigint,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "dish_id" bigint,
    "dish_name" text,
    "paired_offer_id" bigint,
    "ask_id" bigint,
    "trade_id" bigint
);

-- Indexes
CREATE INDEX "meal_offer_today_idx" ON "meal_offer" USING btree ("college_id", "day", "status");
CREATE INDEX "meal_offer_giver_idx" ON "meal_offer" USING btree ("giver_id", "day");
CREATE INDEX "meal_offer_claimer_idx" ON "meal_offer" USING btree ("claimer_id", "day");
CREATE INDEX "meal_offer_release_idx" ON "meal_offer" USING btree ("status", "release_at");
CREATE INDEX "meal_offer_conversation_id_idx" ON "meal_offer" USING btree ("conversation_id");

--
-- Class MealTrade as table meal_trade
--
CREATE TABLE "meal_trade" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "owner_id" bigint NOT NULL,
    "meal_type" text NOT NULL,
    "day" text NOT NULL,
    "release_at" timestamp without time zone NOT NULL,
    "have_dish_id" bigint NOT NULL,
    "have_dish_name" text NOT NULL,
    "want_dish_id" bigint,
    "want_dish_name" text,
    "status" text NOT NULL DEFAULT 'open'::text,
    "partner_id" bigint,
    "paired_trade_id" bigint,
    "give_offer_id" bigint,
    "get_offer_id" bigint,
    "paired_at" timestamp without time zone,
    "closed_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "meal_trade_today_idx" ON "meal_trade" USING btree ("college_id", "day", "meal_type", "status");
CREATE INDEX "meal_trade_owner_idx" ON "meal_trade" USING btree ("owner_id", "day");

--
-- Class Message as table message
--
CREATE TABLE "message" (
    "id" bigserial PRIMARY KEY,
    "conversation_id" bigint NOT NULL,
    "sender_id" bigint NOT NULL,
    "body" text NOT NULL,
    "kind" text NOT NULL DEFAULT 'text'::text,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "message_conversation_id_idx" ON "message" USING btree ("conversation_id", "id");
CREATE INDEX "message_sender_id_idx" ON "message" USING btree ("sender_id");

--
-- Class Notification as table notification
--
CREATE TABLE "notification" (
    "id" bigserial PRIMARY KEY,
    "recipient_id" bigint NOT NULL,
    "actor_id" bigint,
    "kind" text NOT NULL,
    "subject_kind" text NOT NULL,
    "subject_id" bigint NOT NULL,
    "subject_title" text,
    "staff_reason" text,
    "read_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "notification_bell_idx" ON "notification" USING btree ("recipient_id", "created_at");
CREATE INDEX "notification_unread_idx" ON "notification" USING btree ("recipient_id", "read_at");
CREATE INDEX "notification_actor_id_idx" ON "notification" USING btree ("actor_id");

--
-- Class NotificationSetting as table notification_setting
--
CREATE TABLE "notification_setting" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "kind" text NOT NULL,
    "push_enabled" boolean NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "notification_setting_student_kind_idx" ON "notification_setting" USING btree ("student_id", "kind");

--
-- Class Photo as table photo
--
CREATE TABLE "photo" (
    "id" bigserial PRIMARY KEY,
    "owner_id" bigint NOT NULL,
    "listing_id" bigint,
    "purpose" text NOT NULL,
    "position" bigint,
    "object_key" text NOT NULL,
    "thumb_key" text,
    "content_type" text NOT NULL,
    "bytes" bigint NOT NULL,
    "width" bigint,
    "height" bigint,
    "status" text NOT NULL DEFAULT 'uploading'::text,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "photo_object_key_idx" ON "photo" USING btree ("object_key");
CREATE UNIQUE INDEX "photo_listing_position_idx" ON "photo" USING btree ("listing_id", "position");
CREATE INDEX "photo_owner_id_idx" ON "photo" USING btree ("owner_id");

--
-- Class PushSubscription as table push_subscription
--
CREATE TABLE "push_subscription" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "endpoint" text NOT NULL,
    "p256dh_key" text NOT NULL,
    "auth_key" text NOT NULL,
    "last_success_at" timestamp without time zone,
    "failure_count" bigint NOT NULL DEFAULT 0,
    "revoked_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "push_subscription_endpoint_idx" ON "push_subscription" USING btree ("endpoint");
CREATE INDEX "push_subscription_student_id_idx" ON "push_subscription" USING btree ("student_id");

--
-- Class Rating as table rating
--
CREATE TABLE "rating" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "rater_id" bigint,
    "rated_student_id" bigint,
    "service_id" bigint,
    "stars" bigint NOT NULL,
    "body" text,
    "based_on_kind" text NOT NULL,
    "based_on_id" bigint NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "removed_at" timestamp without time zone,
    "removed_by" bigint,
    "removed_reason" text,
    "reported_at" timestamp without time zone,
    "reported_by" bigint
);

-- Indexes
CREATE UNIQUE INDEX "rating_rater_service_idx" ON "rating" USING btree ("rater_id", "service_id");
CREATE UNIQUE INDEX "rating_rater_student_idx" ON "rating" USING btree ("rater_id", "rated_student_id");
CREATE INDEX "rating_service_idx" ON "rating" USING btree ("service_id", "id");
CREATE INDEX "rating_rated_student_idx" ON "rating" USING btree ("rated_student_id", "id");
CREATE INDEX "rating_staff_idx" ON "rating" USING btree ("college_id", "reported_at");
CREATE INDEX "rating_removed_by_idx" ON "rating" USING btree ("removed_by");
CREATE INDEX "rating_reported_by_idx" ON "rating" USING btree ("reported_by");

--
-- Class Service as table service
--
CREATE TABLE "service" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "owner_id" bigint NOT NULL,
    "category_id" bigint NOT NULL,
    "name" text NOT NULL,
    "description" text NOT NULL,
    "contact_note" text,
    "price_note" text,
    "hours" text,
    "area" text,
    "poster_photo_id" bigint,
    "status" text NOT NULL DEFAULT 'pending_review'::text,
    "reviewed_by" bigint,
    "reviewed_at" timestamp without time zone,
    "review_note" text,
    "unlisted_at" timestamp without time zone,
    "delete_after" timestamp without time zone,
    "rating_sum" bigint NOT NULL DEFAULT 0,
    "rating_count" bigint NOT NULL DEFAULT 0,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "service_college_status_idx" ON "service" USING btree ("college_id", "status");
CREATE INDEX "service_delete_after_idx" ON "service" USING btree ("delete_after");
CREATE INDEX "service_owner_id_idx" ON "service" USING btree ("owner_id");
CREATE INDEX "service_category_id_idx" ON "service" USING btree ("category_id");
CREATE INDEX "service_poster_photo_id_idx" ON "service" USING btree ("poster_photo_id");
CREATE INDEX "service_reviewed_by_idx" ON "service" USING btree ("reviewed_by");

--
-- Class ServiceView as table service_view
--
CREATE TABLE "service_view" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "service_id" bigint NOT NULL,
    "viewed_on" timestamp without time zone NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "service_view_day_idx" ON "service_view" USING btree ("student_id", "service_id", "viewed_on");
CREATE INDEX "service_view_service_id_idx" ON "service_view" USING btree ("service_id");

--
-- Class Setting as table setting
--
CREATE TABLE "setting" (
    "id" bigserial PRIMARY KEY,
    "key" text NOT NULL,
    "value" text NOT NULL,
    "updated_by" bigint,
    "updated_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "setting_key_idx" ON "setting" USING btree ("key");
CREATE INDEX "setting_updated_by_idx" ON "setting" USING btree ("updated_by");

--
-- Class StaffInvite as table staff_invite
--
CREATE TABLE "staff_invite" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "email" text NOT NULL,
    "name" text NOT NULL,
    "keycloak_user_id" uuid NOT NULL,
    "invited_by_id" bigint NOT NULL,
    "invited_by_name" text NOT NULL,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" timestamp without time zone NOT NULL,
    "last_sent_at" timestamp without time zone,
    "send_count" bigint NOT NULL DEFAULT 0,
    "accepted_at" timestamp without time zone,
    "revoked_at" timestamp without time zone
);

-- Indexes
CREATE INDEX "staff_invite_email_idx" ON "staff_invite" USING btree ("email");
CREATE INDEX "staff_invite_keycloak_user_id_idx" ON "staff_invite" USING btree ("keycloak_user_id");
CREATE INDEX "staff_invite_college_id_idx" ON "staff_invite" USING btree ("college_id");

--
-- Class Student as table student
--
CREATE TABLE "student" (
    "id" bigserial PRIMARY KEY,
    "college_id" bigint NOT NULL,
    "keycloak_user_id" uuid NOT NULL,
    "email" text NOT NULL,
    "username" text NOT NULL,
    "major" text,
    "avatar_photo_id" bigint,
    "role" text NOT NULL DEFAULT 'student'::text,
    "viewing_college_id" bigint,
    "onboarding_completed_at" timestamp without time zone,
    "rating_sum" bigint NOT NULL DEFAULT 0,
    "rating_count" bigint NOT NULL DEFAULT 0,
    "deleted_at" timestamp without time zone,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "student_keycloak_user_id_idx" ON "student" USING btree ("keycloak_user_id");
CREATE UNIQUE INDEX "student_email_idx" ON "student" USING btree ("email");
CREATE UNIQUE INDEX "student_college_username_idx" ON "student" USING btree ("college_id", "username");
CREATE INDEX "student_avatar_photo_id_idx" ON "student" USING btree ("avatar_photo_id");
CREATE INDEX "student_viewing_college_id_idx" ON "student" USING btree ("viewing_college_id");

--
-- Class UserCategoryInterest as table user_category_interest
--
CREATE TABLE "user_category_interest" (
    "id" bigserial PRIMARY KEY,
    "student_id" bigint NOT NULL,
    "category_id" bigint NOT NULL,
    "score" double precision NOT NULL DEFAULT 0.0,
    "updated_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "user_category_interest_pair_idx" ON "user_category_interest" USING btree ("student_id", "category_id");
CREATE INDEX "user_category_interest_top_idx" ON "user_category_interest" USING btree ("student_id", "score");

--
-- Class CloudStorageEntry as table serverpod_cloud_storage
--
CREATE TABLE "serverpod_cloud_storage" (
    "id" bigserial PRIMARY KEY,
    "storageId" text NOT NULL,
    "path" text NOT NULL,
    "addedTime" timestamp without time zone NOT NULL,
    "expiration" timestamp without time zone,
    "byteData" bytea NOT NULL,
    "verified" boolean NOT NULL,
    "contentType" text,
    "cacheControl" text,
    "contentDisposition" text,
    "contentEncoding" text,
    "customMetadata" text
);

-- Indexes
CREATE UNIQUE INDEX "serverpod_cloud_storage_path_idx" ON "serverpod_cloud_storage" USING btree ("storageId", "path");
CREATE INDEX "serverpod_cloud_storage_expiration" ON "serverpod_cloud_storage" USING btree ("expiration");

--
-- Class CloudStorageDirectDownloadEntry as table serverpod_cloud_storage_direct_download
--
CREATE TABLE "serverpod_cloud_storage_direct_download" (
    "id" bigserial PRIMARY KEY,
    "storageId" text NOT NULL,
    "path" text NOT NULL,
    "expiration" timestamp without time zone NOT NULL,
    "authKey" text NOT NULL,
    "downloadFileName" text,
    "contentType" text
);

-- Indexes
CREATE UNIQUE INDEX "serverpod_cloud_storage_direct_download_auth_key" ON "serverpod_cloud_storage_direct_download" USING btree ("authKey");
CREATE INDEX "serverpod_cloud_storage_direct_download_expiration" ON "serverpod_cloud_storage_direct_download" USING btree ("expiration");

--
-- Class CloudStorageDirectUploadEntry as table serverpod_cloud_storage_direct_upload
--
CREATE TABLE "serverpod_cloud_storage_direct_upload" (
    "id" bigserial PRIMARY KEY,
    "storageId" text NOT NULL,
    "path" text NOT NULL,
    "expiration" timestamp without time zone NOT NULL,
    "authKey" text NOT NULL,
    "maxFileSize" bigint NOT NULL DEFAULT 10485760,
    "contentLength" bigint,
    "preventOverwrite" boolean NOT NULL DEFAULT false,
    "contentType" text,
    "cacheControl" text,
    "contentDisposition" text,
    "contentEncoding" text,
    "customMetadata" text
);

-- Indexes
CREATE UNIQUE INDEX "serverpod_cloud_storage_direct_upload_storage_path" ON "serverpod_cloud_storage_direct_upload" USING btree ("storageId", "path");

--
-- Class FutureCallEntry as table serverpod_future_call
--
CREATE TABLE "serverpod_future_call" (
    "id" bigserial PRIMARY KEY,
    "name" text NOT NULL,
    "time" timestamp without time zone NOT NULL,
    "serializedObject" text,
    "serverId" text NOT NULL,
    "identifier" text,
    "scheduling" json
);

-- Indexes
CREATE INDEX "serverpod_future_call_time_idx" ON "serverpod_future_call" USING btree ("time");
CREATE INDEX "serverpod_future_call_serverId_idx" ON "serverpod_future_call" USING btree ("serverId");
CREATE INDEX "serverpod_future_call_identifier_idx" ON "serverpod_future_call" USING btree ("identifier");

--
-- Class FutureCallClaimEntry as table serverpod_future_call_claim
--
CREATE TABLE "serverpod_future_call_claim" (
    "id" bigserial PRIMARY KEY,
    "futureCallId" bigint,
    "lastHeartbeatTime" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "future_call_unique_idx" ON "serverpod_future_call_claim" USING btree ("futureCallId");

--
-- Class ServerHealthConnectionInfo as table serverpod_health_connection_info
--
CREATE TABLE "serverpod_health_connection_info" (
    "id" bigserial PRIMARY KEY,
    "serverId" text NOT NULL,
    "timestamp" timestamp without time zone NOT NULL,
    "active" bigint NOT NULL,
    "closing" bigint NOT NULL,
    "idle" bigint NOT NULL,
    "granularity" bigint NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "serverpod_health_connection_info_timestamp_idx" ON "serverpod_health_connection_info" USING btree ("timestamp", "serverId", "granularity");

--
-- Class ServerHealthMetric as table serverpod_health_metric
--
CREATE TABLE "serverpod_health_metric" (
    "id" bigserial PRIMARY KEY,
    "name" text NOT NULL,
    "serverId" text NOT NULL,
    "timestamp" timestamp without time zone NOT NULL,
    "isHealthy" boolean NOT NULL,
    "value" double precision NOT NULL,
    "granularity" bigint NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "serverpod_health_metric_timestamp_idx" ON "serverpod_health_metric" USING btree ("timestamp", "serverId", "name", "granularity");

--
-- Class LogEntry as table serverpod_log
--
CREATE TABLE "serverpod_log" (
    "id" bigserial PRIMARY KEY,
    "sessionLogId" bigint NOT NULL,
    "messageId" bigint,
    "reference" text,
    "serverId" text NOT NULL,
    "time" timestamp without time zone NOT NULL,
    "logLevel" bigint NOT NULL,
    "message" text NOT NULL,
    "error" text,
    "stackTrace" text,
    "order" bigint NOT NULL
);

-- Indexes
CREATE INDEX "serverpod_log_sessionLogId_idx" ON "serverpod_log" USING btree ("sessionLogId", "order");

--
-- Class MessageLogEntry as table serverpod_message_log
--
CREATE TABLE "serverpod_message_log" (
    "id" bigserial PRIMARY KEY,
    "sessionLogId" bigint NOT NULL,
    "serverId" text NOT NULL,
    "messageId" bigint NOT NULL,
    "endpoint" text NOT NULL,
    "messageName" text NOT NULL,
    "duration" double precision NOT NULL,
    "error" text,
    "stackTrace" text,
    "slow" boolean NOT NULL,
    "order" bigint NOT NULL
);

-- Indexes
CREATE INDEX "serverpod_message_log_sessionLogId_idx" ON "serverpod_message_log" USING btree ("sessionLogId", "order");

--
-- Class MethodInfo as table serverpod_method
--
CREATE TABLE "serverpod_method" (
    "id" bigserial PRIMARY KEY,
    "endpoint" text NOT NULL,
    "method" text NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "serverpod_method_endpoint_method_idx" ON "serverpod_method" USING btree ("endpoint", "method");

--
-- Class DatabaseMigrationVersion as table serverpod_migrations
--
CREATE TABLE "serverpod_migrations" (
    "id" bigserial PRIMARY KEY,
    "module" text NOT NULL,
    "version" text NOT NULL,
    "timestamp" timestamp without time zone
);

-- Indexes
CREATE UNIQUE INDEX "serverpod_migrations_ids" ON "serverpod_migrations" USING btree ("module");

--
-- Class QueryLogEntry as table serverpod_query_log
--
CREATE TABLE "serverpod_query_log" (
    "id" bigserial PRIMARY KEY,
    "serverId" text NOT NULL,
    "sessionLogId" bigint NOT NULL,
    "messageId" bigint,
    "query" text NOT NULL,
    "duration" double precision NOT NULL,
    "numRows" bigint,
    "error" text,
    "stackTrace" text,
    "slow" boolean NOT NULL,
    "order" bigint NOT NULL
);

-- Indexes
CREATE INDEX "serverpod_query_log_sessionLogId_idx" ON "serverpod_query_log" USING btree ("sessionLogId", "order");

--
-- Class ReadWriteTestEntry as table serverpod_readwrite_test
--
CREATE TABLE "serverpod_readwrite_test" (
    "id" bigserial PRIMARY KEY,
    "number" bigint NOT NULL
);

--
-- Class RuntimeSettings as table serverpod_runtime_settings
--
CREATE TABLE "serverpod_runtime_settings" (
    "id" bigserial PRIMARY KEY,
    "logSettings" json NOT NULL,
    "logSettingsOverrides" json NOT NULL,
    "logServiceCalls" boolean NOT NULL,
    "logMalformedCalls" boolean NOT NULL
);

--
-- Class SessionLogEntry as table serverpod_session_log
--
CREATE TABLE "serverpod_session_log" (
    "id" bigserial PRIMARY KEY,
    "serverId" text NOT NULL,
    "time" timestamp without time zone NOT NULL,
    "module" text,
    "endpoint" text,
    "method" text,
    "duration" double precision,
    "numQueries" bigint,
    "slow" boolean,
    "error" text,
    "stackTrace" text,
    "authenticatedUserId" bigint,
    "userId" text,
    "isOpen" boolean,
    "touched" timestamp without time zone NOT NULL
);

-- Indexes
CREATE INDEX "serverpod_session_log_serverid_idx" ON "serverpod_session_log" USING btree ("serverId");
CREATE INDEX "serverpod_session_log_time_idx" ON "serverpod_session_log" USING btree ("time");
CREATE INDEX "serverpod_session_log_touched_idx" ON "serverpod_session_log" USING btree ("touched");
CREATE INDEX "serverpod_session_log_isopen_idx" ON "serverpod_session_log" USING btree ("isOpen");

--
-- Foreign relations for "activity_day" table
--
ALTER TABLE ONLY "activity_day"
    ADD CONSTRAINT "activity_day_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "agent_audit" table
--
ALTER TABLE ONLY "agent_audit"
    ADD CONSTRAINT "agent_audit_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "agent_audit"
    ADD CONSTRAINT "agent_audit_fk_1"
    FOREIGN KEY("agent_connection_id")
    REFERENCES "agent_connection"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "agent_connection" table
--
ALTER TABLE ONLY "agent_connection"
    ADD CONSTRAINT "agent_connection_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "answer_check" table
--
ALTER TABLE ONLY "answer_check"
    ADD CONSTRAINT "answer_check_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "answer_check"
    ADD CONSTRAINT "answer_check_fk_1"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "answer_check"
    ADD CONSTRAINT "answer_check_fk_2"
    FOREIGN KEY("post_id")
    REFERENCES "looking_for_post"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "auction" table
--
ALTER TABLE ONLY "auction"
    ADD CONSTRAINT "auction_fk_0"
    FOREIGN KEY("listing_id")
    REFERENCES "listing"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "auction"
    ADD CONSTRAINT "auction_fk_1"
    FOREIGN KEY("leader_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "auction"
    ADD CONSTRAINT "auction_fk_2"
    FOREIGN KEY("winner_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "auction_bid_grant" table
--
ALTER TABLE ONLY "auction_bid_grant"
    ADD CONSTRAINT "auction_bid_grant_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "auction_bid_grant"
    ADD CONSTRAINT "auction_bid_grant_fk_1"
    FOREIGN KEY("agent_connection_id")
    REFERENCES "agent_connection"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "auction_bid_grant"
    ADD CONSTRAINT "auction_bid_grant_fk_2"
    FOREIGN KEY("auction_id")
    REFERENCES "auction"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "auction_follow" table
--
ALTER TABLE ONLY "auction_follow"
    ADD CONSTRAINT "auction_follow_fk_0"
    FOREIGN KEY("auction_id")
    REFERENCES "auction"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "auction_follow"
    ADD CONSTRAINT "auction_follow_fk_1"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "bid" table
--
ALTER TABLE ONLY "bid"
    ADD CONSTRAINT "bid_fk_0"
    FOREIGN KEY("auction_id")
    REFERENCES "auction"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "bid"
    ADD CONSTRAINT "bid_fk_1"
    FOREIGN KEY("bidder_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "bid_request" table
--
ALTER TABLE ONLY "bid_request"
    ADD CONSTRAINT "bid_request_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "bid_request"
    ADD CONSTRAINT "bid_request_fk_1"
    FOREIGN KEY("agent_connection_id")
    REFERENCES "agent_connection"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "bid_request"
    ADD CONSTRAINT "bid_request_fk_2"
    FOREIGN KEY("auction_id")
    REFERENCES "auction"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "bid_request"
    ADD CONSTRAINT "bid_request_fk_3"
    FOREIGN KEY("bid_id")
    REFERENCES "bid"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "bookmark" table
--
ALTER TABLE ONLY "bookmark"
    ADD CONSTRAINT "bookmark_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "bounty_claim" table
--
ALTER TABLE ONLY "bounty_claim"
    ADD CONSTRAINT "bounty_claim_fk_0"
    FOREIGN KEY("post_id")
    REFERENCES "looking_for_post"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "bounty_claim"
    ADD CONSTRAINT "bounty_claim_fk_1"
    FOREIGN KEY("claimant_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "bounty_claim"
    ADD CONSTRAINT "bounty_claim_fk_2"
    FOREIGN KEY("message_id")
    REFERENCES "message"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "category" table
--
ALTER TABLE ONLY "category"
    ADD CONSTRAINT "category_fk_0"
    FOREIGN KEY("parent_id")
    REFERENCES "category"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "conversation" table
--
ALTER TABLE ONLY "conversation"
    ADD CONSTRAINT "conversation_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "conversation_participant" table
--
ALTER TABLE ONLY "conversation_participant"
    ADD CONSTRAINT "conversation_participant_fk_0"
    FOREIGN KEY("conversation_id")
    REFERENCES "conversation"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "conversation_participant"
    ADD CONSTRAINT "conversation_participant_fk_1"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "embedding" table
--
ALTER TABLE ONLY "embedding"
    ADD CONSTRAINT "embedding_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "idempotency_record" table
--
ALTER TABLE ONLY "idempotency_record"
    ADD CONSTRAINT "idempotency_record_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "listing" table
--
ALTER TABLE ONLY "listing"
    ADD CONSTRAINT "listing_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "listing"
    ADD CONSTRAINT "listing_fk_1"
    FOREIGN KEY("seller_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "listing"
    ADD CONSTRAINT "listing_fk_2"
    FOREIGN KEY("category_id")
    REFERENCES "category"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "listing"
    ADD CONSTRAINT "listing_fk_3"
    FOREIGN KEY("sold_to_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "listing_view" table
--
ALTER TABLE ONLY "listing_view"
    ADD CONSTRAINT "listing_view_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "listing_view"
    ADD CONSTRAINT "listing_view_fk_1"
    FOREIGN KEY("listing_id")
    REFERENCES "listing"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "looking_for_post" table
--
ALTER TABLE ONLY "looking_for_post"
    ADD CONSTRAINT "looking_for_post_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "looking_for_post"
    ADD CONSTRAINT "looking_for_post_fk_1"
    FOREIGN KEY("requester_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "looking_for_post"
    ADD CONSTRAINT "looking_for_post_fk_2"
    FOREIGN KEY("category_id")
    REFERENCES "category"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "looking_for_post"
    ADD CONSTRAINT "looking_for_post_fk_3"
    FOREIGN KEY("settled_claimant_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "looking_for_view" table
--
ALTER TABLE ONLY "looking_for_view"
    ADD CONSTRAINT "looking_for_view_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "looking_for_view"
    ADD CONSTRAINT "looking_for_view_fk_1"
    FOREIGN KEY("post_id")
    REFERENCES "looking_for_post"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "match_alert" table
--
ALTER TABLE ONLY "match_alert"
    ADD CONSTRAINT "match_alert_fk_0"
    FOREIGN KEY("post_id")
    REFERENCES "looking_for_post"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "match_alert"
    ADD CONSTRAINT "match_alert_fk_1"
    FOREIGN KEY("recipient_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "meal_ask" table
--
ALTER TABLE ONLY "meal_ask"
    ADD CONSTRAINT "meal_ask_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "meal_ask"
    ADD CONSTRAINT "meal_ask_fk_1"
    FOREIGN KEY("asker_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "meal_dish" table
--
ALTER TABLE ONLY "meal_dish"
    ADD CONSTRAINT "meal_dish_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "meal_offer" table
--
ALTER TABLE ONLY "meal_offer"
    ADD CONSTRAINT "meal_offer_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "meal_offer"
    ADD CONSTRAINT "meal_offer_fk_1"
    FOREIGN KEY("giver_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "meal_offer"
    ADD CONSTRAINT "meal_offer_fk_2"
    FOREIGN KEY("claimer_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "meal_offer"
    ADD CONSTRAINT "meal_offer_fk_3"
    FOREIGN KEY("conversation_id")
    REFERENCES "conversation"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "meal_trade" table
--
ALTER TABLE ONLY "meal_trade"
    ADD CONSTRAINT "meal_trade_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "meal_trade"
    ADD CONSTRAINT "meal_trade_fk_1"
    FOREIGN KEY("owner_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "meal_trade"
    ADD CONSTRAINT "meal_trade_fk_2"
    FOREIGN KEY("partner_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "message" table
--
ALTER TABLE ONLY "message"
    ADD CONSTRAINT "message_fk_0"
    FOREIGN KEY("conversation_id")
    REFERENCES "conversation"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "message"
    ADD CONSTRAINT "message_fk_1"
    FOREIGN KEY("sender_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "notification" table
--
ALTER TABLE ONLY "notification"
    ADD CONSTRAINT "notification_fk_0"
    FOREIGN KEY("recipient_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "notification"
    ADD CONSTRAINT "notification_fk_1"
    FOREIGN KEY("actor_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "notification_setting" table
--
ALTER TABLE ONLY "notification_setting"
    ADD CONSTRAINT "notification_setting_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "photo" table
--
ALTER TABLE ONLY "photo"
    ADD CONSTRAINT "photo_fk_0"
    FOREIGN KEY("owner_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "photo"
    ADD CONSTRAINT "photo_fk_1"
    FOREIGN KEY("listing_id")
    REFERENCES "listing"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "push_subscription" table
--
ALTER TABLE ONLY "push_subscription"
    ADD CONSTRAINT "push_subscription_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "rating" table
--
ALTER TABLE ONLY "rating"
    ADD CONSTRAINT "rating_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "rating"
    ADD CONSTRAINT "rating_fk_1"
    FOREIGN KEY("rater_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "rating"
    ADD CONSTRAINT "rating_fk_2"
    FOREIGN KEY("rated_student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "rating"
    ADD CONSTRAINT "rating_fk_3"
    FOREIGN KEY("service_id")
    REFERENCES "service"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "rating"
    ADD CONSTRAINT "rating_fk_4"
    FOREIGN KEY("removed_by")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "rating"
    ADD CONSTRAINT "rating_fk_5"
    FOREIGN KEY("reported_by")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "service" table
--
ALTER TABLE ONLY "service"
    ADD CONSTRAINT "service_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "service"
    ADD CONSTRAINT "service_fk_1"
    FOREIGN KEY("owner_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "service"
    ADD CONSTRAINT "service_fk_2"
    FOREIGN KEY("category_id")
    REFERENCES "category"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "service"
    ADD CONSTRAINT "service_fk_3"
    FOREIGN KEY("poster_photo_id")
    REFERENCES "photo"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "service"
    ADD CONSTRAINT "service_fk_4"
    FOREIGN KEY("reviewed_by")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "service_view" table
--
ALTER TABLE ONLY "service_view"
    ADD CONSTRAINT "service_view_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "service_view"
    ADD CONSTRAINT "service_view_fk_1"
    FOREIGN KEY("service_id")
    REFERENCES "service"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "setting" table
--
ALTER TABLE ONLY "setting"
    ADD CONSTRAINT "setting_fk_0"
    FOREIGN KEY("updated_by")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "staff_invite" table
--
ALTER TABLE ONLY "staff_invite"
    ADD CONSTRAINT "staff_invite_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "student" table
--
ALTER TABLE ONLY "student"
    ADD CONSTRAINT "student_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "student"
    ADD CONSTRAINT "student_fk_1"
    FOREIGN KEY("avatar_photo_id")
    REFERENCES "photo"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "student"
    ADD CONSTRAINT "student_fk_2"
    FOREIGN KEY("viewing_college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "user_category_interest" table
--
ALTER TABLE ONLY "user_category_interest"
    ADD CONSTRAINT "user_category_interest_fk_0"
    FOREIGN KEY("student_id")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "user_category_interest"
    ADD CONSTRAINT "user_category_interest_fk_1"
    FOREIGN KEY("category_id")
    REFERENCES "category"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- Foreign relations for "serverpod_future_call_claim" table
--
ALTER TABLE ONLY "serverpod_future_call_claim"
    ADD CONSTRAINT "serverpod_future_call_claim_fk_0"
    FOREIGN KEY("futureCallId")
    REFERENCES "serverpod_future_call"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- Foreign relations for "serverpod_log" table
--
ALTER TABLE ONLY "serverpod_log"
    ADD CONSTRAINT "serverpod_log_fk_0"
    FOREIGN KEY("sessionLogId")
    REFERENCES "serverpod_session_log"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- Foreign relations for "serverpod_message_log" table
--
ALTER TABLE ONLY "serverpod_message_log"
    ADD CONSTRAINT "serverpod_message_log_fk_0"
    FOREIGN KEY("sessionLogId")
    REFERENCES "serverpod_session_log"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- Foreign relations for "serverpod_query_log" table
--
ALTER TABLE ONLY "serverpod_query_log"
    ADD CONSTRAINT "serverpod_query_log_fk_0"
    FOREIGN KEY("sessionLogId")
    REFERENCES "serverpod_session_log"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261228092049024', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261228092049024', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
