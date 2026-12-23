BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "answer_check" ADD COLUMN "category_id" bigint;
--
-- ACTION ALTER TABLE
--
ALTER TABLE "embedding" ADD COLUMN "alert_checked_at" timestamp without time zone;
--
-- ACTION CREATE TABLE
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
-- ACTION CREATE FOREIGN KEY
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
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261217040904386', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261217040904386', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
