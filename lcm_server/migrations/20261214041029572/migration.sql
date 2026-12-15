BEGIN;

--
-- ACTION CREATE TABLE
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
-- ACTION ALTER TABLE
--
ALTER TABLE "service" ADD COLUMN "rating_sum" bigint NOT NULL DEFAULT 0;
ALTER TABLE "service" ADD COLUMN "rating_count" bigint NOT NULL DEFAULT 0;
--
-- ACTION CREATE FOREIGN KEY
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
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261214041029572', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261214041029572', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
