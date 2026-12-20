import { throwProblem } from '../../lib/problem';
import { api } from '../http';
import type { RegionsService } from '../interfaces';

export const regionsServiceHttp: RegionsService = {
  async list() {
    const { data, error } = await api.GET('/v1/regions');
    if (error) throwProblem(error);
    return data;
  },
};
