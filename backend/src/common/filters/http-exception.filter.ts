import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { Request, Response } from 'express';

@Catch()
export class HttpExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(HttpExceptionFilter.name);

  catch(exception: unknown, host: ArgumentsHost): void {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();
    const request = ctx.getRequest<Request>();

    let statusCode = HttpStatus.INTERNAL_SERVER_ERROR;
    let message: string | string[] = 'Lỗi hệ thống nội bộ';
    let errorName = 'InternalServerError';
    let details: Record<string, unknown> | undefined;

    if (exception instanceof HttpException) {
      statusCode = exception.getStatus();
      const res = exception.getResponse();
      if (typeof res === 'string') {
        message = res;
        errorName = exception.name;
      } else if (typeof res === 'object' && res !== null) {
        const body = res as Record<string, unknown>;
        message = (body.message as string | string[]) ?? exception.message;
        errorName = (body.error as string) ?? exception.name;
        const { message: _m, error: _e, statusCode: _s, ...rest } = body;
        if (Object.keys(rest).length > 0) {
          details = rest;
        }
      }
    } else if (exception instanceof Prisma.PrismaClientKnownRequestError) {
      if (exception.code === 'P2002') {
        statusCode = HttpStatus.CONFLICT;
        errorName = 'ConflictException';
        message = 'Dữ liệu đã tồn tại hoặc xung đột khóa duy nhất';
      } else if (exception.code === 'P2025') {
        statusCode = HttpStatus.NOT_FOUND;
        errorName = 'NotFoundException';
        message = 'Không tìm thấy bản ghi tương ứng';
      } else {
        statusCode = HttpStatus.BAD_REQUEST;
        errorName = 'DatabaseRequestError';
        message = 'Yêu cầu thao tác dữ liệu không hợp lệ';
      }
    } else if (exception instanceof Prisma.PrismaClientValidationError) {
      statusCode = HttpStatus.BAD_REQUEST;
      errorName = 'ValidationError';
      message = 'Tham số truy vấn dữ liệu không hợp lệ';
    } else if (exception instanceof Error) {
      this.logger.error(
        `Unhandled exception on ${request.method} ${request.url}: ${exception.message}`,
        exception.stack,
      );
    }

    response.status(statusCode).json({
      statusCode,
      error: errorName,
      message,
      ...(details ?? {}),
      path: request.url,
      timestamp: new Date().toISOString(),
    });
  }
}
