-- ==========================================
-- TRUNCATE DE DADOS (APAGA DADOS, MANTÉM ESTRUTURA)
-- ==========================================

-- 1. Desativa temporariamente as verificações de chaves estrangeiras
SET session_replication_role = 'replica';

-- 2. Limpa os dados de todas as tabelas públicas da aplicação em ordem segura
TRUNCATE TABLE 
  public.transactions,
  public.recurring_expenses,
  public.recurring_incomes,
  public.accounts,
  public.categories,
  public.profiles 
RESTART IDENTITY CASCADE;

-- 3. Limpa os utilizadores do sistema de autenticação do Supabase
TRUNCATE TABLE auth.users CASCADE;

-- 4. Restaura as verificações de chaves estrangeiras
SET session_replication_role = 'origin';