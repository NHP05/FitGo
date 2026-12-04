-- CreateEnum
CREATE TYPE "UserRole" AS ENUM ('MEMBER', 'GYM_PARTNER', 'ADMIN');

-- CreateEnum
CREATE TYPE "MembershipTier" AS ENUM ('FREE', 'PREMIUM_B2B2C', 'PREMIUM_B2C');

-- CreateEnum
CREATE TYPE "ExperienceLevel" AS ENUM ('BEGINNER', 'INTERMEDIATE', 'ADVANCED');

-- CreateEnum
CREATE TYPE "GymPartnerTier" AS ENUM ('PILOT', 'STANDARD', 'PRO');

-- CreateEnum
CREATE TYPE "GymPartnerStatus" AS ENUM ('ACTIVE', 'SUSPENDED');

-- CreateEnum
CREATE TYPE "MembershipCodeStatus" AS ENUM ('AVAILABLE', 'ACTIVATED', 'EXPIRED', 'REVOKED');

-- CreateEnum
CREATE TYPE "WorkoutSessionStatus" AS ENUM ('IN_PROGRESS', 'COMPLETED', 'CANCELLED');

-- CreateEnum
CREATE TYPE "WalletTransactionType" AS ENUM ('WORKOUT_REWARD', 'STREAK_BONUS', 'VOUCHER_REDEEM', 'ADMIN_ADJUST');

-- CreateEnum
CREATE TYPE "VoucherCategory" AS ENUM ('F_AND_B', 'NUTRITION_MART', 'APPAREL');

-- CreateEnum
CREATE TYPE "VoucherRedemptionStatus" AS ENUM ('ISSUED', 'USED', 'EXPIRED');

-- CreateEnum
CREATE TYPE "B2cPlanCode" AS ENUM ('MONTHLY_79K', 'QUARTERLY_199K', 'YEARLY_599K');

-- CreateEnum
CREATE TYPE "PaymentProvider" AS ENUM ('MOMO', 'ZALOPAY', 'VNPAY');

-- CreateEnum
CREATE TYPE "SubscriptionOrderStatus" AS ENUM ('PENDING', 'PAID', 'FAILED');

-- CreateTable
CREATE TABLE "users" (
    "id" TEXT NOT NULL,
    "email" VARCHAR(150) NOT NULL,
    "password_hash" VARCHAR(255) NOT NULL,
    "full_name" VARCHAR(120) NOT NULL,
    "role" "UserRole" NOT NULL DEFAULT 'MEMBER',
    "membership_tier" "MembershipTier" NOT NULL DEFAULT 'FREE',
    "membership_expires_at" TIMESTAMP(3),
    "home_gym_id" TEXT,
    "streak_days" INTEGER NOT NULL DEFAULT 0,
    "longest_streak" INTEGER NOT NULL DEFAULT 0,
    "last_workout_date" TIMESTAMP(3),
    "fitness_goal" VARCHAR(120),
    "experience_level" "ExperienceLevel" NOT NULL DEFAULT 'BEGINNER',
    "sessions_per_week" INTEGER NOT NULL DEFAULT 3,
    "height_cm" INTEGER,
    "weight_kg" DECIMAL(5,2),
    "medical_disclaimer_accepted" BOOLEAN NOT NULL DEFAULT false,
    "medical_disclaimer_accepted_at" TIMESTAMP(3),
    "profile_completed" BOOLEAN NOT NULL DEFAULT false,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "gym_partners" (
    "id" TEXT NOT NULL,
    "owner_user_id" TEXT,
    "code_prefix" VARCHAR(20) NOT NULL,
    "name" VARCHAR(150) NOT NULL,
    "address" VARCHAR(255) NOT NULL,
    "district" VARCHAR(80) NOT NULL,
    "partner_tier" "GymPartnerTier" NOT NULL DEFAULT 'PILOT',
    "member_quota" INTEGER NOT NULL DEFAULT 500,
    "status" "GymPartnerStatus" NOT NULL DEFAULT 'ACTIVE',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "gym_partners_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "membership_codes" (
    "id" TEXT NOT NULL,
    "code" VARCHAR(40) NOT NULL,
    "gym_partner_id" TEXT NOT NULL,
    "plan_name" VARCHAR(120) NOT NULL DEFAULT 'FitGo Premium B2B2C',
    "duration_days" INTEGER NOT NULL DEFAULT 90,
    "bonus_fit_points" INTEGER NOT NULL DEFAULT 100,
    "status" "MembershipCodeStatus" NOT NULL DEFAULT 'AVAILABLE',
    "note" VARCHAR(255),
    "activated_by_user_id" TEXT,
    "activated_at" TIMESTAMP(3),
    "expires_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "membership_codes_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "exercises" (
    "id" TEXT NOT NULL,
    "code" VARCHAR(40) NOT NULL,
    "name" VARCHAR(120) NOT NULL,
    "target_muscles" VARCHAR(120) NOT NULL,
    "difficulty" "ExperienceLevel" NOT NULL DEFAULT 'BEGINNER',
    "prescription" VARCHAR(80) NOT NULL,
    "target_reps" INTEGER NOT NULL DEFAULT 12,
    "points_per_rep" INTEGER NOT NULL DEFAULT 10,
    "base_reward_points" INTEGER NOT NULL DEFAULT 50,
    "guide_summary" TEXT NOT NULL,
    "safety_note" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "sort_order" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "exercises_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "workout_sessions" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "gym_partner_id" TEXT,
    "title" VARCHAR(150) NOT NULL,
    "duration_sec" INTEGER NOT NULL DEFAULT 0,
    "total_reps" INTEGER NOT NULL DEFAULT 0,
    "fit_points_earned" INTEGER NOT NULL DEFAULT 0,
    "is_sample_plan" BOOLEAN NOT NULL DEFAULT true,
    "status" "WorkoutSessionStatus" NOT NULL DEFAULT 'COMPLETED',
    "started_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "completed_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "workout_sessions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ai_logs" (
    "id" TEXT NOT NULL,
    "workout_session_id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "exercise_id" TEXT,
    "exercise_code" VARCHAR(40) NOT NULL,
    "rep_count" INTEGER NOT NULL DEFAULT 0,
    "accuracy_score" DOUBLE PRECISION NOT NULL DEFAULT 0,
    "posture_errors" JSONB NOT NULL DEFAULT '[]',
    "avg_inference_ms" INTEGER NOT NULL DEFAULT 28,
    "client_platform" VARCHAR(40) NOT NULL DEFAULT 'flutter-web',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ai_logs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "wallets" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "balance_fit_points" INTEGER NOT NULL DEFAULT 0,
    "lifetime_earned" INTEGER NOT NULL DEFAULT 0,
    "lifetime_spent" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "wallets_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "wallet_transactions" (
    "id" TEXT NOT NULL,
    "wallet_id" TEXT NOT NULL,
    "type" "WalletTransactionType" NOT NULL,
    "amount" INTEGER NOT NULL,
    "balance_before" INTEGER NOT NULL,
    "balance_after" INTEGER NOT NULL,
    "reference_id" VARCHAR(80),
    "description" VARCHAR(255) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "wallet_transactions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "vouchers" (
    "id" TEXT NOT NULL,
    "code" VARCHAR(40) NOT NULL,
    "category" "VoucherCategory" NOT NULL,
    "partner_name" VARCHAR(100) NOT NULL,
    "title" VARCHAR(180) NOT NULL,
    "description" TEXT,
    "discount_label" VARCHAR(80),
    "cost_fit_points" INTEGER NOT NULL,
    "stock" INTEGER NOT NULL DEFAULT 100,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "valid_until" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "vouchers_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "voucher_redemptions" (
    "id" TEXT NOT NULL,
    "redemption_code" VARCHAR(40) NOT NULL,
    "qr_payload" VARCHAR(255) NOT NULL,
    "user_id" TEXT NOT NULL,
    "voucher_id" TEXT NOT NULL,
    "gym_partner_id" TEXT,
    "cost_fit_points" INTEGER NOT NULL,
    "balance_before" INTEGER NOT NULL,
    "balance_after" INTEGER NOT NULL,
    "status" "VoucherRedemptionStatus" NOT NULL DEFAULT 'ISSUED',
    "redeemed_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "used_at" TIMESTAMP(3),
    "expires_at" TIMESTAMP(3),

    CONSTRAINT "voucher_redemptions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "subscription_orders" (
    "id" TEXT NOT NULL,
    "order_code" VARCHAR(40) NOT NULL,
    "user_id" TEXT NOT NULL,
    "plan_code" "B2cPlanCode" NOT NULL,
    "amount_vnd" INTEGER NOT NULL,
    "duration_days" INTEGER NOT NULL,
    "payment_provider" "PaymentProvider" NOT NULL,
    "status" "SubscriptionOrderStatus" NOT NULL DEFAULT 'PAID',
    "paid_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "subscription_orders_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE INDEX "users_home_gym_id_streak_days_idx" ON "users"("home_gym_id", "streak_days");

-- CreateIndex
CREATE INDEX "users_role_idx" ON "users"("role");

-- CreateIndex
CREATE UNIQUE INDEX "gym_partners_code_prefix_key" ON "gym_partners"("code_prefix");

-- CreateIndex
CREATE INDEX "gym_partners_owner_user_id_idx" ON "gym_partners"("owner_user_id");

-- CreateIndex
CREATE INDEX "gym_partners_status_idx" ON "gym_partners"("status");

-- CreateIndex
CREATE UNIQUE INDEX "membership_codes_code_key" ON "membership_codes"("code");

-- CreateIndex
CREATE INDEX "membership_codes_gym_partner_id_status_idx" ON "membership_codes"("gym_partner_id", "status");

-- CreateIndex
CREATE INDEX "membership_codes_activated_by_user_id_idx" ON "membership_codes"("activated_by_user_id");

-- CreateIndex
CREATE UNIQUE INDEX "exercises_code_key" ON "exercises"("code");

-- CreateIndex
CREATE INDEX "exercises_is_active_sort_order_idx" ON "exercises"("is_active", "sort_order");

-- CreateIndex
CREATE INDEX "workout_sessions_user_id_completed_at_idx" ON "workout_sessions"("user_id", "completed_at");

-- CreateIndex
CREATE INDEX "workout_sessions_gym_partner_id_completed_at_idx" ON "workout_sessions"("gym_partner_id", "completed_at");

-- CreateIndex
CREATE INDEX "ai_logs_workout_session_id_idx" ON "ai_logs"("workout_session_id");

-- CreateIndex
CREATE INDEX "ai_logs_user_id_created_at_idx" ON "ai_logs"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "ai_logs_exercise_code_idx" ON "ai_logs"("exercise_code");

-- CreateIndex
CREATE UNIQUE INDEX "wallets_user_id_key" ON "wallets"("user_id");

-- CreateIndex
CREATE INDEX "wallet_transactions_wallet_id_created_at_idx" ON "wallet_transactions"("wallet_id", "created_at");

-- CreateIndex
CREATE INDEX "wallet_transactions_type_created_at_idx" ON "wallet_transactions"("type", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "vouchers_code_key" ON "vouchers"("code");

-- CreateIndex
CREATE INDEX "vouchers_category_is_active_idx" ON "vouchers"("category", "is_active");

-- CreateIndex
CREATE UNIQUE INDEX "voucher_redemptions_redemption_code_key" ON "voucher_redemptions"("redemption_code");

-- CreateIndex
CREATE INDEX "voucher_redemptions_user_id_redeemed_at_idx" ON "voucher_redemptions"("user_id", "redeemed_at");

-- CreateIndex
CREATE INDEX "voucher_redemptions_gym_partner_id_redeemed_at_idx" ON "voucher_redemptions"("gym_partner_id", "redeemed_at");

-- CreateIndex
CREATE INDEX "voucher_redemptions_voucher_id_idx" ON "voucher_redemptions"("voucher_id");

-- CreateIndex
CREATE INDEX "voucher_redemptions_status_idx" ON "voucher_redemptions"("status");

-- CreateIndex
CREATE UNIQUE INDEX "subscription_orders_order_code_key" ON "subscription_orders"("order_code");

-- CreateIndex
CREATE INDEX "subscription_orders_user_id_created_at_idx" ON "subscription_orders"("user_id", "created_at");

-- AddForeignKey
ALTER TABLE "users" ADD CONSTRAINT "users_home_gym_id_fkey" FOREIGN KEY ("home_gym_id") REFERENCES "gym_partners"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "gym_partners" ADD CONSTRAINT "gym_partners_owner_user_id_fkey" FOREIGN KEY ("owner_user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "membership_codes" ADD CONSTRAINT "membership_codes_gym_partner_id_fkey" FOREIGN KEY ("gym_partner_id") REFERENCES "gym_partners"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "membership_codes" ADD CONSTRAINT "membership_codes_activated_by_user_id_fkey" FOREIGN KEY ("activated_by_user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "workout_sessions" ADD CONSTRAINT "workout_sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "workout_sessions" ADD CONSTRAINT "workout_sessions_gym_partner_id_fkey" FOREIGN KEY ("gym_partner_id") REFERENCES "gym_partners"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ai_logs" ADD CONSTRAINT "ai_logs_workout_session_id_fkey" FOREIGN KEY ("workout_session_id") REFERENCES "workout_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ai_logs" ADD CONSTRAINT "ai_logs_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ai_logs" ADD CONSTRAINT "ai_logs_exercise_id_fkey" FOREIGN KEY ("exercise_id") REFERENCES "exercises"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "wallets" ADD CONSTRAINT "wallets_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "wallet_transactions" ADD CONSTRAINT "wallet_transactions_wallet_id_fkey" FOREIGN KEY ("wallet_id") REFERENCES "wallets"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "voucher_redemptions" ADD CONSTRAINT "voucher_redemptions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "voucher_redemptions" ADD CONSTRAINT "voucher_redemptions_voucher_id_fkey" FOREIGN KEY ("voucher_id") REFERENCES "vouchers"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "voucher_redemptions" ADD CONSTRAINT "voucher_redemptions_gym_partner_id_fkey" FOREIGN KEY ("gym_partner_id") REFERENCES "gym_partners"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "subscription_orders" ADD CONSTRAINT "subscription_orders_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Integrity Check Constraints (Anti-Negative Wallet Balance & Voucher Stock)
ALTER TABLE "wallets" ADD CONSTRAINT "wallets_balance_fit_points_non_negative" CHECK ("balance_fit_points" >= 0);
ALTER TABLE "vouchers" ADD CONSTRAINT "vouchers_stock_non_negative" CHECK ("stock" >= 0);
ALTER TABLE "vouchers" ADD CONSTRAINT "vouchers_cost_fit_points_positive" CHECK ("cost_fit_points" > 0);
