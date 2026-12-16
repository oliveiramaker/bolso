# Bolso — preparação Open Finance

Esta etapa prepara a estrutura, mas **não conecta contas bancárias ainda**.

## O que foi adicionado
- Tela Bancos no aplicativo.
- Tabelas isoladas para conexões, contas e transações bancárias.
- RLS: usuários autenticados só podem ler seus próprios registros.
- Escritas reservadas ao backend confiável (service role).
- Edge Function `open-finance-status` para verificar configuração sem expor segredos.

## Pré-requisitos
1. Criar/vincular um projeto Supabase para o Bolso.
2. Aplicar a migration `supabase/migrations/202612160001_open_finance.sql`.
3. Fazer deploy da função `open-finance-status`.
4. Quando houver contrato/credenciais, cadastrar os segredos no Supabase:
   - `OPEN_FINANCE_PROVIDER=pluggy`
   - `PLUGGY_CLIENT_ID`
   - `PLUGGY_CLIENT_SECRET`

Nunca coloque credenciais no JavaScript do navegador, no repositório, em variáveis `VITE_*` ou no armazenamento local do dispositivo.

## Ainda não implementado
- OAuth/consentimento real do provedor.
- Criação de conexão/Item Pluggy.
- Webhooks assinados e sincronização incremental.
- Importação/deduplicação de contas e transações.
- Gestão de revogação e expiração de consentimento.

A Edge Function de status **não** cria conexões nem retorna dados bancários. Não habilite a conexão real até concluir os itens acima e revisar segurança, privacidade e requisitos regulatórios/contratuais do provedor.

## Testes
Use primeiro o Sandbox do provedor e contas de teste. Não use credenciais bancárias reais no desenvolvimento.
