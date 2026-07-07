import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { Observable } from 'rxjs';
import { map } from 'rxjs/operators';

export interface ResponseEnvelope<T> {
  data: T | null;
  error: null | { code: string; message: string; details?: unknown };
  meta: Record<string, unknown>;
}

@Injectable()
export class ResponseInterceptor<T> implements NestInterceptor<T, ResponseEnvelope<T>> {
  intercept(
    _context: ExecutionContext,
    next: CallHandler<T>,
  ): Observable<ResponseEnvelope<T>> {
    return next.handle().pipe(
      map((payload): ResponseEnvelope<T> => {
        // Allow handlers to provide their own meta via { data, meta } convention.
        if (
          payload &&
          typeof payload === 'object' &&
          'data' in (payload as Record<string, unknown>) &&
          'meta' in (payload as Record<string, unknown>)
        ) {
          const p = payload as unknown as { data: T; meta: Record<string, unknown> };
          return { data: p.data ?? null, error: null, meta: p.meta ?? {} };
        }
        return { data: payload ?? null, error: null, meta: {} };
      }),
    );
  }
}
