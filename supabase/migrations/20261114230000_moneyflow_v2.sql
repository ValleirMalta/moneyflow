-- ==========================================
-- MONEYFLOW - INSTALAÇÃO DO BANCO DO ZERO (v2)
-- Requer PostgreSQL 15+ (padrão atual do Supabase)
-- ==========================================

-- ------------------------------------------
-- 0. Extensões e enums
-- ------------------------------------------
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pg_cron;   -- para o agendamento de recorrências

CREATE TYPE transaction_type AS ENUM ('income', 'expense');
CREATE TYPE account_type AS ENUM ('checking', 'savings', 'investment', 'credit', 'cash');
CREATE TYPE recurrence_type AS ENUM ('fixed', 'installment');

-- ------------------------------------------
-- 1. Tabelas Base (Com chaves compostas para blindagem IDOR)
-- ------------------------------------------npx supabase stop --no-backup

-- Profiles (Espelho de auth.users)
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  full_name TEXT,
  avatar_url TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Categories
CREATE TABLE public.categories (
  id UUID DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type transaction_type NOT NULL,
  icon TEXT,
  color TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT categories_pkey PRIMARY KEY (id),
  CONSTRAINT categories_id_user_key UNIQUE (id, user_id)
);

-- Accounts (Com saldo inicial / opening_balance)
CREATE TABLE public.accounts (
  id UUID DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type account_type NOT NULL DEFAULT 'checking',
  opening_balance NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  color TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT accounts_pkey PRIMARY KEY (id),
  CONSTRAINT accounts_id_user_key UNIQUE (id, user_id)
);

-- Recurring Incomes
CREATE TABLE public.recurring_incomes (
  id UUID DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  account_id UUID NOT NULL,
  category_id UUID NOT NULL,
  name TEXT NOT NULL,
  amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
  day_of_month INT NOT NULL CHECK (day_of_month BETWEEN 1 AND 31),
  competence_start_date DATE NOT NULL,
  competence_end_date DATE,
  is_active BOOLEAN DEFAULT TRUE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT recurring_incomes_pkey PRIMARY KEY (id),
  CONSTRAINT recurring_incomes_id_user_key UNIQUE (id, user_id),
  CONSTRAINT ri_account_owner FOREIGN KEY (account_id, user_id) REFERENCES public.accounts(id, user_id) ON DELETE CASCADE,
  CONSTRAINT ri_category_owner FOREIGN KEY (category_id, user_id) REFERENCES public.categories(id, user_id) ON DELETE RESTRICT
);

-- Recurring Expenses
CREATE TABLE public.recurring_expenses (
  id UUID DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  account_id UUID NOT NULL,
  category_id UUID NOT NULL,
  name TEXT NOT NULL,
  amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
  day_of_month INT NOT NULL CHECK (day_of_month BETWEEN 1 AND 31),
  recurrence_type recurrence_type NOT NULL DEFAULT 'fixed',
  total_installments INT CHECK (total_installments > 1),
  competence_start_date DATE NOT NULL,
  competence_end_date DATE,
  is_active BOOLEAN DEFAULT TRUE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT recurring_expenses_pkey PRIMARY KEY (id),
  CONSTRAINT recurring_expenses_id_user_key UNIQUE (id, user_id),
  CONSTRAINT re_account_owner FOREIGN KEY (account_id, user_id) REFERENCES public.accounts(id, user_id) ON DELETE CASCADE,
  CONSTRAINT re_category_owner FOREIGN KEY (category_id, user_id) REFERENCES public.categories(id, user_id) ON DELETE RESTRICT
);

-- Transactions (Com suporte a transferências e FKs compostas contra IDOR)
CREATE TABLE public.transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  account_id UUID NOT NULL,
  category_id UUID,
  transfer_id UUID,
  recurring_income_id UUID,
  recurring_expense_id UUID,
  name TEXT NOT NULL,
  amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
  type transaction_type NOT NULL,
  date DATE NOT NULL,
  installment_number INT,
  total_installments INT,
  is_paid BOOLEAN DEFAULT FALSE NOT NULL,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  CONSTRAINT transactions_category_or_transfer_chk CHECK (category_id IS NOT NULL OR transfer_id IS NOT NULL),
  CONSTRAINT tx_account_owner FOREIGN KEY (account_id, user_id) REFERENCES public.accounts(id, user_id) ON DELETE CASCADE,
  CONSTRAINT tx_category_owner FOREIGN KEY (category_id, user_id) REFERENCES public.categories(id, user_id) ON DELETE RESTRICT,
  CONSTRAINT tx_recurring_income_owner FOREIGN KEY (recurring_income_id, user_id) REFERENCES public.recurring_incomes(id, user_id) ON DELETE SET NULL,
  CONSTRAINT tx_recurring_expense_owner FOREIGN KEY (recurring_expense_id, user_id) REFERENCES public.recurring_expenses(id, user_id) ON DELETE SET NULL
);

-- ------------------------------------------
-- 2. Coerência entre tipo da categoria e tipo do movimento
-- ------------------------------------------
CREATE OR REPLACE FUNCTION public.check_category_kind()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  v_cat_type  transaction_type;
  v_expected  transaction_type;
BEGIN
  IF NEW.category_id IS NULL THEN
    RETURN NEW;  -- transferências não têm categoria
  END IF;

  IF TG_NARGS > 0 THEN
    v_expected := TG_ARGV[0]::transaction_type;
  ELSE
    v_expected := NEW.type;
  END IF;

  SELECT type INTO v_cat_type FROM public.categories WHERE id = NEW.category_id;

  IF v_cat_type IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'A categoria é de % e não pode ser usada em um movimento de %.',
      v_cat_type, v_expected
      USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_tx_category_kind
  BEFORE INSERT OR UPDATE OF category_id, type ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION public.check_category_kind();

CREATE TRIGGER trg_ri_category_kind
  BEFORE INSERT OR UPDATE OF category_id ON public.recurring_incomes
  FOR EACH ROW EXECUTE FUNCTION public.check_category_kind('income');

CREATE TRIGGER trg_re_category_kind
  BEFORE INSERT OR UPDATE OF category_id ON public.recurring_expenses
  FOR EACH ROW EXECUTE FUNCTION public.check_category_kind('expense');

-- ------------------------------------------
-- 3. Índices de Performance e Unicidade
-- ------------------------------------------
CREATE INDEX idx_transactions_recurring_expense ON public.transactions(recurring_expense_id);
CREATE INDEX idx_transactions_recurring_income  ON public.transactions(recurring_income_id);
CREATE INDEX idx_transactions_category          ON public.transactions(category_id);
CREATE INDEX idx_transactions_transfer          ON public.transactions(transfer_id);
CREATE INDEX idx_recurring_incomes_user         ON public.recurring_incomes(user_id);
CREATE INDEX idx_recurring_expenses_user        ON public.recurring_expenses(user_id);
CREATE INDEX idx_transactions_user_date         ON public.transactions(user_id, date);

-- Impede duplicar a mesma ocorrência de uma regra no mesmo dia
CREATE UNIQUE INDEX uq_tx_recurring_expense_date
  ON public.transactions (recurring_expense_id, date)
  WHERE recurring_expense_id IS NOT NULL;
CREATE UNIQUE INDEX uq_tx_recurring_income_date
  ON public.transactions (recurring_income_id, date)
  WHERE recurring_income_id IS NOT NULL;

-- ------------------------------------------
-- 4. Atualização automática de updated_at
-- ------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at := NOW();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_accounts_updated_at
  BEFORE UPDATE ON public.accounts
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_transactions_updated_at
  BEFORE UPDATE ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ------------------------------------------
-- 5. Sincronização de utilizador (auth.users -> profiles)
-- ------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, avatar_url)
  VALUES (
    NEW.id,
    NEW.email,
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'avatar_url'
  )
  ON CONFLICT (id) DO UPDATE SET
    email      = EXCLUDED.email,
    full_name  = COALESCE(EXCLUDED.full_name, public.profiles.full_name),
    avatar_url = COALESCE(EXCLUDED.avatar_url, public.profiles.avatar_url);
  RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Mantém o email em profiles sincronizado quando muda no auth
CREATE OR REPLACE FUNCTION public.handle_user_email_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.profiles SET email = NEW.email WHERE id = NEW.id;
  RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_email_changed
  AFTER UPDATE OF email ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_user_email_change();

-- O utilizador não pode alterar o email diretamente na tabela profiles
REVOKE UPDATE ON public.profiles FROM authenticated;
GRANT UPDATE (full_name, avatar_url) ON public.profiles TO authenticated;

-- ------------------------------------------
-- 6. Row Level Security (RLS)
-- ------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recurring_incomes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recurring_expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users view own profile" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users update own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users manage own categories" ON public.categories FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users manage own accounts" ON public.accounts FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users manage own recurring_incomes" ON public.recurring_incomes FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users manage own recurring_expenses" ON public.recurring_expenses FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users manage own transactions" ON public.transactions FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- ------------------------------------------
-- 7. Views de leitura (security_invoker: respeitam o RLS)
-- ------------------------------------------
CREATE OR REPLACE VIEW public.account_balances
WITH (security_invoker = true) AS
SELECT
  a.id AS account_id,
  a.user_id,
  a.name,
  a.type,
  a.opening_balance + COALESCE(SUM(
    CASE
      WHEN t.type = 'income'  THEN  t.amount
      WHEN t.type = 'expense' THEN -t.amount
    END
  ) FILTER (WHERE t.is_paid), 0) AS balance
FROM public.accounts a
LEFT JOIN public.transactions t ON t.account_id = a.id
GROUP BY a.id, a.user_id, a.name, a.type, a.opening_balance;

-- Resumo mensal sem transferências
CREATE OR REPLACE VIEW public.monthly_summary
WITH (security_invoker = true) AS
SELECT
  t.user_id,
  date_trunc('month', t.date)::date AS month,
  COALESCE(SUM(t.amount) FILTER (WHERE t.type = 'income'  AND t.is_paid), 0)  AS income_paid,
  COALESCE(SUM(t.amount) FILTER (WHERE t.type = 'income'),  0)                AS income_total,
  COALESCE(SUM(t.amount) FILTER (WHERE t.type = 'expense' AND t.is_paid), 0)  AS expense_paid,
  COALESCE(SUM(t.amount) FILTER (WHERE t.type = 'expense'), 0)                AS expense_total
FROM public.transactions t
WHERE t.transfer_id IS NULL
GROUP BY t.user_id, date_trunc('month', t.date);

-- ------------------------------------------
-- 8. RPCs (Funções de Negócio)
-- ------------------------------------------

-- 8.1 Parcelamentos (com arredondamento perfeito na última parcela)
CREATE OR REPLACE FUNCTION public.create_installment_expense(
  p_name                TEXT,
  p_total_amount        NUMERIC(12, 2),
  p_total_installments  INT,
  p_current_installment INT,
  p_current_month_date  DATE,
  p_account_id          UUID,
  p_category_id         UUID
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id     UUID := auth.uid();
  v_base        NUMERIC(12, 2);
  v_last        NUMERIC(12, 2);
  v_start       DATE;
  v_rec_id      UUID;
  v_tx_date     DATE;
  v_tx_amount   NUMERIC(12, 2);
  i             INT;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Não autenticado.';
  END IF;
  IF p_name IS NULL OR btrim(p_name) = '' THEN
    RAISE EXCEPTION 'O nome é obrigatório.';
  END IF;
  IF p_total_amount IS NULL OR p_total_amount <= 0 THEN
    RAISE EXCEPTION 'O valor total deve ser maior que zero.';
  END IF;
  IF p_total_installments IS NULL OR p_total_installments < 2 THEN
    RAISE EXCEPTION 'O número de parcelas deve ser pelo menos 2.';
  END IF;
  IF p_current_installment IS NULL
     OR p_current_installment NOT BETWEEN 1 AND p_total_installments THEN
    RAISE EXCEPTION 'A parcela atual deve estar entre 1 e %.', p_total_installments;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.accounts WHERE id = p_account_id AND user_id = v_user_id) THEN
    RAISE EXCEPTION 'Acesso negado: conta inválida.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.categories WHERE id = p_category_id AND user_id = v_user_id AND type = 'expense') THEN
    RAISE EXCEPTION 'Acesso negado: categoria de despesa inválida.';
  END IF;

  v_base  := ROUND(p_total_amount / p_total_installments, 2);
  v_last  := p_total_amount - v_base * (p_total_installments - 1);
  v_start := (p_current_month_date - make_interval(months => p_current_installment - 1))::DATE;

  INSERT INTO public.recurring_expenses (
    user_id, account_id, category_id, name, amount, day_of_month,
    recurrence_type, total_installments, competence_start_date
  ) VALUES (
    v_user_id, p_account_id, p_category_id, btrim(p_name), v_base,
    EXTRACT(DAY FROM p_current_month_date)::INT,
    'installment', p_total_installments, v_start
  )
  RETURNING id INTO v_rec_id;

  FOR i IN 1..p_total_installments LOOP
    v_tx_date   := (v_start + make_interval(months => i - 1))::DATE;
    v_tx_amount := CASE WHEN i = p_total_installments THEN v_last ELSE v_base END;

    INSERT INTO public.transactions (
      user_id, account_id, category_id, recurring_expense_id,
      name, amount, type, date, installment_number, total_installments, is_paid
    ) VALUES (
      v_user_id, p_account_id, p_category_id, v_rec_id,
      btrim(p_name) || ' (' || i || '/' || p_total_installments || ')',
      v_tx_amount, 'expense', v_tx_date, i, p_total_installments,
      v_tx_date <= CURRENT_DATE
    );
  END LOOP;

  RETURN v_rec_id;
END;
$$;

-- 8.2 Transferência entre contas do mesmo utilizador
CREATE OR REPLACE FUNCTION public.create_transfer(
  p_from_account UUID,
  p_to_account   UUID,
  p_amount       NUMERIC(12, 2),
  p_date         DATE DEFAULT CURRENT_DATE,
  p_name         TEXT DEFAULT 'Transferência',
  p_notes        TEXT DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id     UUID := auth.uid();
  v_transfer_id UUID := gen_random_uuid();
  v_paid        BOOLEAN := p_date <= CURRENT_DATE;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Não autenticado.';
  END IF;
  IF p_from_account = p_to_account THEN
    RAISE EXCEPTION 'A conta de origem e destino devem ser diferentes.';
  END IF;
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'O valor deve ser maior que zero.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.accounts WHERE id = p_from_account AND user_id = v_user_id)
     OR NOT EXISTS (SELECT 1 FROM public.accounts WHERE id = p_to_account AND user_id = v_user_id) THEN
    RAISE EXCEPTION 'Acesso negado: conta inválida.';
  END IF;

  -- Saída na origem
  INSERT INTO public.transactions (
    user_id, account_id, category_id, transfer_id, name, amount, type, date, is_paid, notes
  ) VALUES (
    v_user_id, p_from_account, NULL, v_transfer_id, p_name, p_amount, 'expense', p_date, v_paid, p_notes
  );

  -- Entrada no destino
  INSERT INTO public.transactions (
    user_id, account_id, category_id, transfer_id, name, amount, type, date, is_paid, notes
  ) VALUES (
    v_user_id, p_to_account, NULL, v_transfer_id, p_name, p_amount, 'income', p_date, v_paid, p_notes
  );

  RETURN v_transfer_id;
END;
$$;

-- 8.3 Gerador de recorrências fixas (acionado via pg_cron)
CREATE OR REPLACE FUNCTION public.generate_recurring_transactions(
  p_reference DATE DEFAULT CURRENT_DATE
)
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_first  DATE := date_trunc('month', p_reference)::DATE;
  v_last   DATE := (date_trunc('month', p_reference) + INTERVAL '1 month - 1 day')::DATE;
  v_days   INT  := EXTRACT(DAY FROM (date_trunc('month', p_reference) + INTERVAL '1 month - 1 day'))::INT;
  v_count  INT  := 0;
  v_rows   INT;
BEGIN
  -- Despesas fixas
  INSERT INTO public.transactions (
    user_id, account_id, category_id, recurring_expense_id,
    name, amount, type, date, is_paid
  )
  SELECT
    r.user_id, r.account_id, r.category_id, r.id,
    r.name, r.amount, 'expense',
    make_date(EXTRACT(YEAR FROM v_first)::INT, EXTRACT(MONTH FROM v_first)::INT,
              LEAST(r.day_of_month, v_days)),
    FALSE
  FROM public.recurring_expenses r
  WHERE r.is_active
    AND r.recurrence_type = 'fixed'
    AND r.competence_start_date <= v_last
    AND (r.competence_end_date IS NULL OR r.competence_end_date >= v_first)
  ON CONFLICT DO NOTHING;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  v_count := v_count + v_rows;

  -- Receitas fixas
  INSERT INTO public.transactions (
    user_id, account_id, category_id, recurring_income_id,
    name, amount, type, date, is_paid
  )
  SELECT
    r.user_id, r.account_id, r.category_id, r.id,
    r.name, r.amount, 'income',
    make_date(EXTRACT(YEAR FROM v_first)::INT, EXTRACT(MONTH FROM v_first)::INT,
              LEAST(r.day_of_month, v_days)),
    FALSE
  FROM public.recurring_incomes r
  WHERE r.is_active
    AND r.competence_start_date <= v_last
    AND (r.competence_end_date IS NULL OR r.competence_end_date >= v_first)
  ON CONFLICT DO NOTHING;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  v_count := v_count + v_rows;

  RETURN v_count;
END;
$$;

-- ------------------------------------------
-- 9. Permissões de Segurança
-- ------------------------------------------
REVOKE ALL ON FUNCTION public.create_installment_expense FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.create_transfer FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.generate_recurring_transactions FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.create_installment_expense TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_transfer TO authenticated;

GRANT SELECT ON public.account_balances TO authenticated;
GRANT SELECT ON public.monthly_summary  TO authenticated;

-- ------------------------------------------
-- 10. Agendamento Automático (pg_cron)
-- ------------------------------------------
-- Executa todos os dias às 03:00 UTC
SELECT cron.schedule(
  'generate-recurring-transactions',
  '0 3 * * *',
  $$SELECT public.generate_recurring_transactions(CURRENT_DATE)$$
);