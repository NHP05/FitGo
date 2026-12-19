-- CreateEnum
CREATE TYPE "Gender" AS ENUM ('MALE', 'FEMALE');

-- CreateEnum
CREATE TYPE "ExerciseGroup" AS ENUM ('LEG', 'CHEST', 'SHOULDER', 'CORE');

-- CreateEnum
CREATE TYPE "ExerciseMeasurement" AS ENUM ('REPS', 'SECONDS');

-- AlterEnum
ALTER TYPE "PaymentProvider" ADD VALUE 'BANK_TRANSFER';

-- AlterTable
ALTER TABLE "exercises" ADD COLUMN     "group_code" "ExerciseGroup" NOT NULL DEFAULT 'LEG',
ADD COLUMN     "group_name" VARCHAR(60) NOT NULL DEFAULT 'Tập chân',
ADD COLUMN     "is_today_featured" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "measurement_type" "ExerciseMeasurement" NOT NULL DEFAULT 'REPS',
ADD COLUMN     "video_url" VARCHAR(255);

-- AlterTable
ALTER TABLE "users" ADD COLUMN     "age" INTEGER,
ADD COLUMN     "ai_turns_remaining" INTEGER NOT NULL DEFAULT 10,
ADD COLUMN     "auto_renew" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "bmi" DOUBLE PRECISION,
ADD COLUMN     "gender" "Gender",
ADD COLUMN     "linked_bank_last4" VARCHAR(8),
ADD COLUMN     "linked_bank_name" VARCHAR(60),
ADD COLUMN     "privacy_consent_accepted" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "privacy_consent_accepted_at" TIMESTAMP(3),
ADD COLUMN     "target_kcal" INTEGER,
ADD COLUMN     "target_protein_g" INTEGER;

-- CreateTable
CREATE TABLE "food_items" (
    "id" TEXT NOT NULL,
    "code" VARCHAR(60) NOT NULL,
    "name" VARCHAR(120) NOT NULL,
    "kcal_per_100g" INTEGER NOT NULL,
    "protein_per_100g" DOUBLE PRECISION NOT NULL,
    "carbs_per_100g" DOUBLE PRECISION NOT NULL,
    "fat_per_100g" DOUBLE PRECISION NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "food_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "meal_logs" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "food_item_id" TEXT NOT NULL,
    "food_name_snapshot" VARCHAR(120) NOT NULL,
    "grams" INTEGER NOT NULL,
    "kcal" INTEGER NOT NULL,
    "protein_g" DOUBLE PRECISION NOT NULL,
    "logged_date_key" VARCHAR(12) NOT NULL,
    "logged_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "meal_logs_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "food_items_code_key" ON "food_items"("code");

-- CreateIndex
CREATE INDEX "food_items_is_active_idx" ON "food_items"("is_active");

-- CreateIndex
CREATE INDEX "meal_logs_user_id_logged_date_key_idx" ON "meal_logs"("user_id", "logged_date_key");

-- CreateIndex
CREATE INDEX "exercises_group_code_sort_order_idx" ON "exercises"("group_code", "sort_order");

-- AddForeignKey
ALTER TABLE "meal_logs" ADD CONSTRAINT "meal_logs_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meal_logs" ADD CONSTRAINT "meal_logs_food_item_id_fkey" FOREIGN KEY ("food_item_id") REFERENCES "food_items"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- CheckConstraints
ALTER TABLE "users" ADD CONSTRAINT "users_ai_turns_remaining_check" CHECK ("ai_turns_remaining" >= 0);
ALTER TABLE "meal_logs" ADD CONSTRAINT "meal_logs_grams_check" CHECK ("grams" > 0);
