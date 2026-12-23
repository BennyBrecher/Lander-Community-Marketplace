BEGIN;

--
-- ACTION CREATE TABLE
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
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "meal_offer_today_idx" ON "meal_offer" USING btree ("college_id", "day", "status");
CREATE INDEX "meal_offer_giver_idx" ON "meal_offer" USING btree ("giver_id", "day");
CREATE INDEX "meal_offer_claimer_idx" ON "meal_offer" USING btree ("claimer_id", "day");
CREATE INDEX "meal_offer_release_idx" ON "meal_offer" USING btree ("status", "release_at");
CREATE INDEX "meal_offer_conversation_id_idx" ON "meal_offer" USING btree ("conversation_id");

--
-- ACTION ALTER TABLE
--
ALTER TABLE "message" ADD COLUMN "kind" text NOT NULL DEFAULT 'text'::text;
--
-- ACTION CREATE FOREIGN KEY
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
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261217045003874', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261217045003874', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
