# Escala da equipe (5x2)

Site da escala semanal. Os colaboradores abrem o link e veem a escala sem login, mas não conseguem alterar nada. Só o gestor, depois de entrar com e-mail e senha, pode mudar turnos e horários.

## Como está montado

| Parte | Onde fica |
|---|---|
| Site | GitHub Pages (este repositório, branch `main`) |
| Dados e login do gestor | Supabase (tabelas criadas por `supabase-setup.sql`) |

## O que o site faz

- **Rolagem de dias:** hoje é sempre a primeira coluna, e dá para arrastar para o lado até 30 dias à frente. Os dias que já passaram ficam na aba Histórico.
- **Semana de segunda a domingo:** a contagem do 5x2 vale nesse intervalo. Uma linha mais escura separa as semanas.
- **Almoço:** os turnos de segunda a sábado têm 9h24 com 1h de almoço (8h24 trabalhadas). Cada colaborador tem um almoço padrão, e o gestor pode mudar o almoço de um dia ou marcar "Definir esse horário de almoço para esse colaborador". O domingo (plantão de 12h) não tem almoço.
- **Ver escala de:** cada colaborador escolhe o próprio nome e vê a lista dos seus próximos dias. A escolha fica guardada no celular.
- **Gestor:** toca num dia para trocar o turno, o horário e o almoço. Nada é travado: dá para colocar quantos dias quiser. O site só avisa quem ficou com menos de 5 ou mais de 5 dias na semana, descanso menor que 11h, horário sem ninguém e almoço que deixa menos de 2 pessoas trabalhando.
- **Replicar na semana:** ao editar um dia, "Salvar e replicar só o horário" copia a entrada e a saída para os outros dias do mesmo turno naquela semana; "Salvar e replicar turno e horário" muda todos os dias de trabalho da semana. Folgas e domingo não mudam.
- **Entrada e saída automáticas:** ao digitar a entrada, a saída aparece sozinha (9h24 depois; 12h no domingo), e vice-versa.
- **Preencher próximos dias:** completa só os dias em branco. Quem trabalha ou folga em cada dia segue a semana anterior; o turno e o horário vêm do padrão de cada pessoa.
- **Equipe:** só o gestor adiciona, renomeia, reordena ou tira colaboradores da escala, e define o padrão de cada um: turno, entrada, saída e almoço. O botão "Aplicar o padrão nos dias já planejados" atualiza os dias de trabalho de hoje em diante.
- **Histórico:** quem trabalhou em qualquer dia e todos os dias de uma pessoa num mês, com as horas trabalhadas. O gestor também vê as últimas alterações.

## Configurar o Supabase (uma vez)

1. Use um projeto do Supabase (pode ser um novo, região South America – São Paulo).
2. **SQL Editor → New query**: cole o `supabase-setup.sql` e clique em **Run**. (Instalação nova já inclui o almoço; o `supabase-atualizacao-almoco.sql` é só para quem instalou a versão anterior.)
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

## Atualizar uma versão que já está no ar

1. **Supabase (só quando vier um arquivo `supabase-atualizacao-*.sql`, como o `supabase-atualizacao-padrao.sql`):** SQL Editor → New query → cole o arquivo → Run. Faça isso **antes** de subir o site novo.
2. **Copie a URL e a chave** do `index.html` que já está no GitHub (as duas linhas de `CLOUD_CONFIG`) para o `index.html` novo.
3. **GitHub:** no repositório, **Add file → Upload files** → arraste os arquivos novos → **Commit changes**. Os arquivos com o mesmo nome são substituídos.
4. Espere 1 ou 2 minutos e recarregue o site. No celular, se ainda aparecer a versão antiga, feche a aba e abra de novo.
