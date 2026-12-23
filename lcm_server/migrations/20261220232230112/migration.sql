BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "listing" ADD COLUMN "sale_via_post_id" bigint;
--
-- ACTION CREATE TABLE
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
-- ACTION CREATE TABLE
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
-- ACTION ALTER TABLE
--
ALTER TABLE "meal_offer" ADD COLUMN "dish_id" bigint;
ALTER TABLE "meal_offer" ADD COLUMN "dish_name" text;
ALTER TABLE "meal_offer" ADD COLUMN "paired_offer_id" bigint;
ALTER TABLE "meal_offer" ADD COLUMN "ask_id" bigint;
ALTER TABLE "meal_offer" ADD COLUMN "trade_id" bigint;
--
-- ACTION CREATE TABLE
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
-- ACTION CREATE FOREIGN KEY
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
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "meal_dish"
    ADD CONSTRAINT "meal_dish_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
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
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261220232230112', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261220232230112', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
