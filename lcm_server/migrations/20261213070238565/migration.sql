BEGIN;

--
-- ACTION CREATE TABLE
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
-- ACTION ALTER TABLE
--
ALTER TABLE "category" ADD COLUMN "retired_at" timestamp without time zone;
--
-- ACTION ALTER TABLE
--
ALTER TABLE "service" ADD COLUMN "price_note" text;
ALTER TABLE "service" ADD COLUMN "hours" text;
ALTER TABLE "service" ADD COLUMN "area" text;
ALTER TABLE "service" ADD COLUMN "review_note" text;
--
-- ACTION CREATE TABLE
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
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "activity_day"
    ADD CONSTRAINT "activity_day_fk_0"
    FOREIGN KEY("college_id")
    REFERENCES "college"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "setting"
    ADD CONSTRAINT "setting_fk_0"
    FOREIGN KEY("updated_by")
    REFERENCES "student"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261213070238565', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261213070238565', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
