import { throwProblem } from '../../lib/problem';
import { api } from '../http';
import type { AdminService } from '../interfaces';

/**
 * Operações `Admin` do contrato: `decideProviderApproval` e a gestão de planos
 * (`listAllPlans`/`updatePlan`, ADR-0019). O servidor continua a ser a autoridade sobre a
 * transição — este serviço só transporta a decisão, nunca a valida a
 * mais (ver `features/admin/adminApprovalSchemas.ts`).
 */
export const adminServiceHttp: AdminService = {
  async decideProviderApproval(providerId, body, idempotencyKey) {
    const { data, error } = await api.PATCH('/v1/admin/providers/{providerId}/approval', {
      params: {
        path: { providerId },
        header: { 'Idempotency-Key': idempotencyKey },
      },
      body,
    });
    if (error) throwProblem(error);
    return data;
  },
  async listAllPlans() {
    const { data, error } = await api.GET('/v1/admin/subscription-plans');
    if (error) throwProblem(error);
    return data;
  },
  async updatePlan(code, body) {
    const { data, error } = await api.PUT('/v1/admin/subscription-plans/{code}', { params: { path: { code } }, body });
    if (error) throwProblem(error);
    return data;
  },
  async listPayments(params) {
    const { data, error } = await api.GET('/v1/admin/payments', { params: { query: params } });
    if (error) throwProblem(error);
    return data;
  },
  async resolvePaymentReview(paymentId, body, idempotencyKey) {
    const { data, error } = await api.POST('/v1/admin/payments/{paymentId}/review-resolution', {
      params: { path: { paymentId }, header: { 'Idempotency-Key': idempotencyKey } },
      body,
    });
    if (error) throwProblem(error);
    return data;
  },
};
