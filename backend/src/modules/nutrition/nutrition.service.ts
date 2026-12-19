import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { getCurrentDateKeyUtc7 } from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateMealLogDto } from './dto/create-meal-log.dto';

@Injectable()
export class NutritionService {
  constructor(private readonly prisma: PrismaService) {}

  async getFoods() {
    const foods = await this.prisma.foodItem.findMany({
      where: { isActive: true },
      orderBy: [{ createdAt: 'asc' }, { name: 'asc' }],
    });
    return { foods };
  }

  async getTodaySummary(userId: string) {
    const dateKey = getCurrentDateKeyUtc7();
    const [user, meals] = await Promise.all([
      this.prisma.user.findUnique({
        where: { id: userId },
        select: {
          id: true,
          heightCm: true,
          weightKg: true,
          age: true,
          gender: true,
          fitnessGoal: true,
          bmi: true,
          targetKcal: true,
          targetProteinG: true,
        },
      }),
      this.prisma.mealLog.findMany({
        where: { userId, loggedDateKey: dateKey },
        orderBy: [{ loggedAt: 'asc' }, { id: 'asc' }],
      }),
    ]);

    if (!user) {
      throw new NotFoundException('Không tìm thấy tài khoản hội viên');
    }

    const totalKcal = meals.reduce((sum, item) => sum + item.kcal, 0);
    const totalProteinG = Number(
      meals.reduce((sum, item) => sum + Number(item.proteinG), 0).toFixed(1),
    );
    const targetKcal = user.targetKcal;
    const isOverTarget = targetKcal !== null && totalKcal > targetKcal;
    const overByKcal =
      isOverTarget && targetKcal !== null ? totalKcal - targetKcal : 0;

    return {
      dateKey,
      profile: {
        heightCm: user.heightCm,
        weightKg: user.weightKg !== null ? Number(user.weightKg) : null,
        age: user.age,
        gender: user.gender,
        fitnessGoal: user.fitnessGoal,
        bmi: user.bmi !== null ? Number(user.bmi) : null,
        targetKcal: user.targetKcal,
        targetProteinG: user.targetProteinG,
      },
      meals,
      totalKcal,
      totalProteinG,
      isOverTarget,
      overByKcal,
    };
  }

  async logMeal(userId: string, dto: CreateMealLogDto) {
    const food = await this.prisma.foodItem.findUnique({
      where: { id: dto.foodItemId },
    });
    if (!food || !food.isActive) {
      throw new NotFoundException('Không tìm thấy thực phẩm trong danh mục');
    }

    const kcal = Math.round((food.kcalPer100g * dto.grams) / 100);
    const proteinG = Number(
      ((food.proteinPer100g * dto.grams) / 100).toFixed(1),
    );
    const dateKey = getCurrentDateKeyUtc7();

    const meal = await this.prisma.mealLog.create({
      data: {
        userId,
        foodItemId: food.id,
        foodNameSnapshot: food.name,
        grams: dto.grams,
        kcal,
        proteinG,
        loggedDateKey: dateKey,
      },
    });

    const summary = await this.getTodaySummary(userId);
    return {
      meal,
      summary,
    };
  }

  async deleteMeal(userId: string, mealId: string) {
    const existing = await this.prisma.mealLog.findUnique({
      where: { id: mealId },
    });
    if (!existing) {
      throw new NotFoundException('Không tìm thấy bữa ăn cần xóa');
    }
    if (existing.userId !== userId) {
      throw new ForbiddenException(
        'Bạn không có quyền xóa bản ghi dinh dưỡng của người khác',
      );
    }

    await this.prisma.mealLog.delete({ where: { id: mealId } });
    const summary = await this.getTodaySummary(userId);
    return {
      deletedId: mealId,
      summary,
    };
  }
}
