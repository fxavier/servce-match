import { z } from 'zod';

export const stepCategorySchema = z.object({
  categoryId: z.string().min(1, 'Escolha uma categoria para continuar.'),
});

export const stepDetailsSchema = z.object({
  title: z
    .string()
    .min(3, 'O título tem de ter pelo menos 3 caracteres.')
    .max(140, 'O título não pode ter mais de 140 caracteres.'),
  description: z.string().max(4000, 'A descrição não pode ter mais de 4000 caracteres.').optional(),
  urgency: z.enum(['LOW', 'NORMAL', 'HIGH', 'URGENT']),
  availability: z.string().max(280, 'Demasiado longo — resuma a disponibilidade.').optional(),
});

export const stepAddressSchema = z.object({
  line1: z.string().min(3, 'Indique a rua/avenida e o bairro.'),
  line2: z.string().optional(),
  city: z.string().min(1, 'Indique a localidade.'),
  // O servidor deriva a província do distrito quando omitida (contrato).
  provinceCode: z.string().optional(),
  regionCode: z.string().min(1, 'Escolha o distrito.'),
});

export const wizardDraftSchema = z.object({
  categoryId: z.string().default(''),
  title: z.string().default(''),
  description: z.string().default(''),
  urgency: z.enum(['LOW', 'NORMAL', 'HIGH', 'URGENT']).default('NORMAL'),
  availability: z.string().default(''),
  line1: z.string().default(''),
  line2: z.string().default(''),
  city: z.string().default(''),
  provinceCode: z.string().default(''),
  regionCode: z.string().default(''),
  imageNames: z.array(z.string()).default([]),
  pendingPublish: z.boolean().default(false),
});

export type WizardDraft = z.infer<typeof wizardDraftSchema>;

export const EMPTY_DRAFT: WizardDraft = wizardDraftSchema.parse({});
