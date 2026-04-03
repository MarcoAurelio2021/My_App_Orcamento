Hoje minha tela principal está com, cadastro de orçamento, relatório do orçamento, Histórico de tipos de serviço. 
# Tela principal
  Menu lateral
Cadastro de orçamento:
  - Nome do cliente:
  - Tecnico
  - Botão: iniciar orçamento

    Regra: Quando eu clicar em iniciar orçamento
    a tela de cadastro de orçamento tem que sumir e ficar só,
    o Relatório do orçamento.


 # Relatório do orçamento 
  - Tipo de serviço
  - Tipo do valor do item
    valor fixo / Percentual (%)
  - Valor unitário
  - Quantidade
    - Botão: adicionar item
    - Botão: Salvar orçamento
    - Botão: Cancelar orçamento
   
   Subtotal
   Total final

   Regra: ao ir adicionando os itens, ele tem que aparecer na listagem abaixo,
   com a opção de editar quantidade, e opção de excluir.

   Regra: todo item que for criado tem que ser salvo, para depois servir de base e sugestão para outros orçamentos

  # O Menu
   - Orçamentos criados,
   - Pesquisar relatórios,
   - Gerenciar tipos de serviços,
   - Dados da empresa
   - Gerar relatório

   # Tela orçamentos criados
    Menu
   - campo de pesquisa para procurar os orçamentos por numero, cliente e data.
   - os orçamentos com a opção de excluir com icone da lixeira

   Regra: a medida que for crescendo a lista de orçamentos
   que o campo de pesquisa fique no topo e que os orçamentos role para cima ou para baixo.

   Ao clicar no orçamento criado: abra as informções do cliente, lista de itens, e me dê a opção de editar o orçamento.
    Botão: Editar
    Ao editar: Quero que apareça os seguintes campos para editar: Nome do cliente, Técnico, Endereço, Forma de pagamento,
    Tipo de desconto: Valor fixo / Percencutal(%), Desconto, Observações.
    Opção de adicionar itens do orçamento, editar os que já existe, como: Qtd - 1 +, Ações: com o campo de editar Valor unitário e Quantidade, Icone com a lixeira, para excluir item.

    Subtotal, Desconto aplicado, Total final

    Botão: Salvar edição
    Botão: Cancelar edição
    Botão: excluir

    # Tela Gerenciar tipos de serviços
      Opção de criar novo serviço
      - Tipo de serviço
      - Tipo do valor
        Valor Fixo / Percentual (%)
      - Campo do valor
      Botão: Criar Serviço
      Botão: Limpar

      Lista de Serviços de rolagem
        Opção de pesquisar tipo de serviço
        Botão: de editar o tipo de serviço
        Botão: de excluir otipo de serviço

        Regra: Os orçamentos que ja foram feitos, não pode ser afetado pelas alterações nos tipos de serviços,
        a alteração so pode valer para novos orçamentos, a não ser que eu edito esses valores dentro do orçamento.

    # Tela Dados da empresa
      - Nome da empresa
      - CNPJ
      - Telefone
      - E-mail
      - Endereço
      Botão: Salvar Dados
      Botão: Limpar Dados

      # Tela Gerar relatório
       Pesquisar relatório
       Escolher relatório

       Botão: Ver PDF - Sem dados da empresa / Com dados da empresa
       Botão: Compartilhar PDF - Sem dados da empresa / Com dados da empresa
       Botão: Compartilhar texto - Sem dados da empresa / Com dados da empresa
    
    # Pesquisa de relatório
      Filros: nome, data, periodo

      Regra: só poder visualizar orçamentos já criados.


      Regra de negocio:
      - Ao adicionar item e escolher tipo de valor do item,
      Itens percentuais incidem apenas sobre a soma dos itens de valor fixo.
      exemplo:
      Item 1: 100
      item 2: 200
      Item 3: 10%

      100 + 200 + 10% = 330

      o que acha? 
      Tem Sugestão de melhoria?