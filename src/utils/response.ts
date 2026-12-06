import { Response } from 'express';

export interface Envelope<T = unknown> {
  success: boolean;
  statusCode: number;
  message: string;
  data?: T;
  timestamp: string;
}

export function ok<T>(res: Response, data: T, message = 'OK', status = 200): Response {
  const body: Envelope<T> = {
    success: true,
    statusCode: status,
    message,
    data,
    timestamp: new Date().toISOString(),
  };
  return res.status(status).json(body);
}

export interface FieldError {
  field: string;
  message: string;
}

export function fail(
  res: Response,
  message: string,
  status = 500,
  code?: string,
  errors?: FieldError[]
): Response {
  const body: Envelope & { code?: string; errors?: FieldError[] } = {
    success: false,
    statusCode: status,
    message,
    timestamp: new Date().toISOString(),
  };
  if (code) body.code = code;
  if (errors?.length) body.errors = errors;
  return res.status(status).json(body);
}
