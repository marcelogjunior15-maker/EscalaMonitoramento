# Escala da equipe (5x2)

Site da escala semanal. Os colaboradores abrem o link e veem a escala sem login, mas não conseguem alterar nada. Só o gestor, depois de entrar com e-mail e senha, pode mudar turnos e horários.

## Como está montado

| Parte | Onde fica |
|---|---|
| Site | GitHub Pages (este repositório, branch `main`) |
| Dados e login do gestor | Supabase (tabelas criadas por `supabase-setup.sql`) |

## O que o site faz

- **Semanas com datas reais**, de domingo a sábado, começando em **06/12/2026**. O site abre sempre na semana de hoje, e o dia de hoje fica marcado.
- **Ver escala de:** cada colaborador escolhe o próprio nome e vê a lista dos seus dias. A escolha fica guardada no celular.
- **Gestor:** toca num dia para trocar o turno (Manhã, Tarde, Noite, Folga) e o horário de entrada e saída. Recebe avisos de 6 ou 7 dias trabalhados, descanso menor que 11h e horário sem ninguém.
- **Semana nova:** se a semana ainda não tem escala, o gestor monta com um toque, copiando a semana anterior ou usando a escala padrão.
- **Domingo:** plantão de 12h (Dia 06:00-18:00 e Noite 18:00-06:00).
- **Equipe:** só o gestor adiciona, renomeia, reordena ou tira colaboradores da escala.
- **Histórico:** quem trabalhou em qualquer dia e todos os dias de uma pessoa num mês, com o total de horas. O gestor também vê as últimas alterações: quem mudou, o quê e quando.
- **Ao vivo:** quem está com o site aberto vê as mudanças do gestor sem recarregar a página.

## Configurar o Supabase (uma vez)

1. Use um projeto do Supabase (pode ser um novo, região South America – São Paulo).
2. **SQL Editor → New query**: cole o `supabase-setup.sql` e clique em **Run**.
3. **Authentication → Users → Add user → Create new user**: crie o e-mail e a senha do gestor com **Auto Confirm User** marcado.
4. **SQL Editor**: rode a linha abaixo, trocando pelo e-mail do gestor:
   ```sql
   insert into public.escala_gestores (user_id)
   select id from auth.users where email = 'gestor@exemplo.com'
   on conflict do nothing;
   ```
5. **Authentication → Sign In / Providers**: desligue **Allow new users to sign up**.
6. **Authentication → URL Configuration**: em **Site URL**, coloque o endereço deste site no GitHub Pages.
7. **Project Settings → API Keys**: copie a **Project URL** e a **Publishable key** e coloque em `CLOUD_CONFIG`, no início do script do `index.html`. A publishable key é pública e pode ficar no site: a proteção está nas regras do banco.

## Publicar no GitHub Pages

**Settings → Pages → Build and deployment**: Source **Deploy from a branch**, branch **main**, pasta **/(root)** → **Save**. Em um ou dois minutos o endereço aparece nessa mesma tela.

## Equipe

Depois de entrar, o gestor vê a aba **Equipe**, onde pode:

- **Adicionar** um colaborador novo. Ele entra no fim da escala, com os dias em branco.
- **Renomear** e mudar a ordem com ↑ e ↓.
- **Tirar da escala** (pede confirmação). A pessoa some da grade, mas o histórico dela continua guardado, e dá para **voltar à escala** depois.

Os colaboradores não veem essa aba e o banco recusa qualquer alteração que não venha do gestor.
