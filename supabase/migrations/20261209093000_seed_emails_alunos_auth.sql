-- ============================================================
-- Fixture acadêmica única: e-mails dos alunos de teste Auth
-- Data: 2026-12-09
-- ============================================================

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM public.user_expandido
        WHERE lower(email) IN (
            'ada.moreira@educlick.com.br',
            'marina.alencar@educlick.com.br'
        )
          AND id NOT IN (
              'd8000000-0000-4000-8000-000000000001'::uuid,
              'd8000000-0000-4000-8000-000000000021'::uuid
          )
    ) THEN
        RAISE EXCEPTION 'Um dos e-mails de teste já está vinculado a outra pessoa';
    END IF;

    UPDATE public.user_expandido
    SET email = CASE id
        WHEN 'd8000000-0000-4000-8000-000000000001'::uuid THEN 'marina.alencar@educlick.com.br'
        WHEN 'd8000000-0000-4000-8000-000000000021'::uuid THEN 'ada.moreira@educlick.com.br'
        ELSE email
    END
    WHERE id IN (
        'd8000000-0000-4000-8000-000000000001'::uuid,
        'd8000000-0000-4000-8000-000000000021'::uuid
    );
END;
$$;
