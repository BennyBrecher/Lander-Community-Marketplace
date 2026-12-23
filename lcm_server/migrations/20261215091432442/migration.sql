BEGIN;

--
-- ACTION CREATE TABLE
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
    "created_at" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "answer_check_student_id_idx" ON "answer_check" USING btree ("student_id");
CREATE INDEX "answer_check_college_id_idx" ON "answer_check" USING btree ("college_id");
CREATE INDEX "answer_check_post_id_idx" ON "answer_check" USING btree ("post_id");

--
-- ACTION CREATE TABLE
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
-- ACTION CREATE FOREIGN KEY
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
-- ACTION CREATE FOREIGN KEY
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
-- MIGRATION VERSION FOR lcm
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('lcm', '20261215091432442', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261215091432442', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();


COMMIT;
