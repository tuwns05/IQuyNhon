CREATE TABLE "agencies" (
	"id" serial PRIMARY KEY NOT NULL,
	"code" varchar(50) NOT NULL,
	"name" varchar(255) NOT NULL,
	"hotline" varchar(30),
	"is_active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "agencies_code_unique" UNIQUE("code")
);
--> statement-breakpoint
CREATE TABLE "users" (
	"id" serial PRIMARY KEY NOT NULL,
	"full_name" varchar(255) NOT NULL,
	"phone" varchar(30),
	"email" varchar(255),
	"password_hash" varchar(255) NOT NULL,
	"role" varchar(30) DEFAULT 'citizen' NOT NULL,
	"agency_id" integer,
	"managed_ward" varchar(100),
	"home_ward" varchar(100),
	"phone_verified_at" timestamp with time zone,
	"urgent_blocked_until" timestamp with time zone,
	"is_active" boolean DEFAULT true NOT NULL,
	"fcm_token" varchar(512),
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "users_phone_unique" UNIQUE("phone"),
	CONSTRAINT "users_email_unique" UNIQUE("email"),
	CONSTRAINT "users_phone_or_email_check" CHECK ("users"."phone" IS NOT NULL OR "users"."email" IS NOT NULL),
	CONSTRAINT "users_role_check" CHECK ("users"."role" IN ('citizen', 'dispatcher', 'agency')),
	CONSTRAINT "users_agency_role_check" CHECK ("users"."role" <> 'agency' OR "users"."agency_id" IS NOT NULL)
);
--> statement-breakpoint
CREATE TABLE "categories" (
	"id" serial PRIMARY KEY NOT NULL,
	"name" varchar(255) NOT NULL,
	"default_agency_id" integer,
	CONSTRAINT "categories_name_unique" UNIQUE("name")
);
--> statement-breakpoint
CREATE TABLE "reports" (
	"id" serial PRIMARY KEY NOT NULL,
	"title" varchar(255) NOT NULL,
	"description" text NOT NULL,
	"lat" double precision NOT NULL,
	"lng" double precision NOT NULL,
	"address" text NOT NULL,
	"ward_name" varchar(100),
	"before_images" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"after_images" jsonb,
	"thumbnail_url" varchar(1024),
	"is_anonymous" boolean DEFAULT false NOT NULL,
	"status" varchar(30) DEFAULT 'PENDING' NOT NULL,
	"priority" varchar(20) DEFAULT 'MEDIUM' NOT NULL,
	"progress_percent" integer DEFAULT 0 NOT NULL,
	"upvote_count" integer DEFAULT 0 NOT NULL,
	"reject_code" varchar(30),
	"reject_reason" text,
	"rating" integer,
	"feedback_note" text,
	"reopen_reason" text,
	"reopen_images" jsonb,
	"report_type" varchar(20) DEFAULT 'NORMAL' NOT NULL,
	"urgent_status" varchar(20),
	"category_id" integer NOT NULL,
	"emergency_type_id" integer,
	"emergency_event_id" integer,
	"citizen_id" integer NOT NULL,
	"dispatcher_id" integer,
	"assigned_agency_id" integer,
	"handled_by_user_id" integer,
	"started_at" timestamp with time zone,
	"verified_at" timestamp with time zone,
	"due_date" timestamp with time zone,
	"resolved_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "reports_lat_check" CHECK ("reports"."lat" >= -90 AND "reports"."lat" <= 90),
	CONSTRAINT "reports_lng_check" CHECK ("reports"."lng" >= -180 AND "reports"."lng" <= 180),
	CONSTRAINT "reports_status_check" CHECK ("reports"."status" IN ('PENDING', 'IN_PROGRESS', 'PENDING_VERIFICATION', 'RESOLVED', 'CLOSED', 'REOPENED', 'REJECTED', 'CANCELLED')),
	CONSTRAINT "reports_priority_check" CHECK ("reports"."priority" IN ('LOW', 'MEDIUM', 'HIGH')),
	CONSTRAINT "reports_progress_percent_check" CHECK ("reports"."progress_percent" >= 0 AND "reports"."progress_percent" <= 100),
	CONSTRAINT "reports_upvote_count_check" CHECK ("reports"."upvote_count" >= 0),
	CONSTRAINT "reports_reject_code_check" CHECK ("reports"."reject_code" IS NULL OR "reports"."reject_code" IN ('SPAM', 'DUPLICATE', 'FALSE_INFO', 'NO_EVIDENCE')),
	CONSTRAINT "reports_rating_check" CHECK ("reports"."rating" IS NULL OR ("reports"."rating" >= 1 AND "reports"."rating" <= 5)),
	CONSTRAINT "reports_report_type_check" CHECK ("reports"."report_type" IN ('NORMAL', 'URGENT')),
	CONSTRAINT "reports_urgent_consistency_check" CHECK (("reports"."report_type" = 'URGENT' AND "reports"."urgent_status" IN ('UNVERIFIED', 'CONFIRMED') AND "reports"."emergency_type_id" IS NOT NULL) OR ("reports"."report_type" = 'NORMAL' AND ("reports"."urgent_status" IS NULL OR "reports"."urgent_status" = 'DOWNGRADED')))
);
--> statement-breakpoint
CREATE TABLE "report_logs" (
	"id" serial PRIMARY KEY NOT NULL,
	"report_id" integer NOT NULL,
	"updated_by_user_id" integer NOT NULL,
	"status" varchar(30) NOT NULL,
	"progress_percent" integer,
	"note" text,
	"image_url" varchar(1024),
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "report_logs_status_check" CHECK ("report_logs"."status" IN ('PENDING', 'IN_PROGRESS', 'PENDING_VERIFICATION', 'RESOLVED', 'CLOSED', 'REOPENED', 'REJECTED', 'CANCELLED')),
	CONSTRAINT "report_logs_progress_percent_check" CHECK ("report_logs"."progress_percent" IS NULL OR ("report_logs"."progress_percent" >= 0 AND "report_logs"."progress_percent" <= 100))
);
--> statement-breakpoint
ALTER TABLE "users" ADD CONSTRAINT "users_agency_id_agencies_id_fk" FOREIGN KEY ("agency_id") REFERENCES "public"."agencies"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "categories" ADD CONSTRAINT "categories_default_agency_id_agencies_id_fk" FOREIGN KEY ("default_agency_id") REFERENCES "public"."agencies"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "reports" ADD CONSTRAINT "reports_category_id_categories_id_fk" FOREIGN KEY ("category_id") REFERENCES "public"."categories"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "reports" ADD CONSTRAINT "reports_citizen_id_users_id_fk" FOREIGN KEY ("citizen_id") REFERENCES "public"."users"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "reports" ADD CONSTRAINT "reports_dispatcher_id_users_id_fk" FOREIGN KEY ("dispatcher_id") REFERENCES "public"."users"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "reports" ADD CONSTRAINT "reports_assigned_agency_id_agencies_id_fk" FOREIGN KEY ("assigned_agency_id") REFERENCES "public"."agencies"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "reports" ADD CONSTRAINT "reports_handled_by_user_id_users_id_fk" FOREIGN KEY ("handled_by_user_id") REFERENCES "public"."users"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "report_logs" ADD CONSTRAINT "report_logs_report_id_reports_id_fk" FOREIGN KEY ("report_id") REFERENCES "public"."reports"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "report_logs" ADD CONSTRAINT "report_logs_updated_by_user_id_users_id_fk" FOREIGN KEY ("updated_by_user_id") REFERENCES "public"."users"("id") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "reports_status_report_type_idx" ON "reports" USING btree ("status","report_type");--> statement-breakpoint
CREATE INDEX "reports_lat_lng_idx" ON "reports" USING btree ("lat","lng");--> statement-breakpoint
CREATE INDEX "reports_citizen_id_idx" ON "reports" USING btree ("citizen_id");--> statement-breakpoint
CREATE INDEX "reports_assigned_agency_id_idx" ON "reports" USING btree ("assigned_agency_id");--> statement-breakpoint
CREATE INDEX "report_logs_report_id_created_at_idx" ON "report_logs" USING btree ("report_id","created_at");