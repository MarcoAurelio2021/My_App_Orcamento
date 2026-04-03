# 📱 Sistema de Orçamentos - Arquitetura e Especificação

## 📌 Visão Geral

Aplicativo para criação, gerenciamento e compartilhamento de orçamentos de serviços, com foco em praticidade, reutilização de itens e geração de relatórios profissionais.

---

# 🧠 Arquitetura do Sistema

## 📄 Entidade: Orçamento

```json
{
  "id": "string",
  "numero": "ORC-2026-0001",
  "nomeCliente": "string",
  "tecnico": "string",
  "endereco": "string",
  "formaPagamento": "string",
  "observacoes": "string",

  "tipoDesconto": "fixo | percentual",
  "desconto": "number",

  "subtotal": "number",
  "totalFinal": "number",

  "status": "rascunho | salvo | cancelado",

  "dataCriacao": "datetime",
  "dataEdicao": "datetime"
}
```

---

## 📦 Entidade: Item do Orçamento

```json
{
  "id": "string",
  "orcamentoId": "string",

  "nomeServico": "string",
  "tipoValor": "fixo | percentual",

  "valorUnitario": "number",
  "percentual": "number",

  "quantidade": "number",

  "valorCalculado": "number"
}
```

---

## 🛠 Entidade: Tipo de Serviço

```json
{
  "id": "string",
  "nome": "string",
  "tipoValorPadrao": "fixo | percentual",
  "valorPadrao": "number",
  "ativo": "boolean"
}
```

---

## 🏢 Entidade: Empresa

```json
{
  "nome": "string",
  "cnpj": "string",
  "telefone": "string",
  "email": "string",
  "endereco": "string"
}
```

---

## 💡 Histórico de Itens

* Todo item utilizado deve ser armazenado como sugestão futura
* Nem todo item deve virar um "tipo de serviço oficial"

---

# 🔄 Fluxo de Telas

## 🏠 Tela Principal

Menu lateral:

* Novo orçamento
* Orçamentos criados
* Relatórios
* Tipos de serviço
* Dados da empresa

---

## ➕ Novo Orçamento

### 🔹 Etapa 1 — Dados do Cliente

Campos:

* Nome do cliente
* Técnico
* Endereço
* Forma de pagamento
* Observações

Botão:

* Iniciar orçamento

### 🔹 Comportamento

Após iniciar:

* O formulário vira um **resumo recolhido**
* Mantém visível com opção de edição

---

### 🔹 Etapa 2 — Adicionar Item

Campos:

* Tipo de serviço (com autocomplete)
* Tipo de valor:

  * Valor fixo
  * Percentual (%)
* Campo dinâmico:

  * Valor ou Percentual
* Quantidade

Botão:

* Adicionar item

---

### 🔹 Etapa 3 — Lista de Itens

Tabela:

| Serviço | Tipo | Valor | Qtd | Subtotal | Ações |
| ------- | ---- | ----- | --- | -------- | ----- |

Ações:

* Editar
* Excluir

---

### 🔹 Etapa 4 — Totais

* Subtotal
* Desconto
* Total final

---

### 🔹 Etapa 5 — Ações

* Salvar orçamento
* Cancelar orçamento
* Rascunho automático

---

## 📂 Orçamentos Criados

### 🔍 Filtros

* Campo de busca
* Filtros rápidos:

  * Hoje
  * Semana
  * Mês
  * Em aberto
  * Finalizados

---

### 📋 Lista

* Scroll vertical
* Itens com:

  * Número
  * Cliente
  * Data
  * Total

Ações:

* Visualizar
* Editar
* Excluir

---

### 🔎 Detalhes do Orçamento

Exibe:

* Dados do cliente
* Lista de itens
* Totais

Ações:

* Editar
* Excluir
* Gerar PDF

---

### ✏️ Edição

Campos editáveis:

* Cliente
* Técnico
* Endereço
* Forma de pagamento
* Desconto
* Itens

---

## 🛠 Gerenciar Tipos de Serviço

### Cadastro

* Nome do serviço
* Tipo de valor
* Valor

Botões:

* Criar serviço
* Limpar

---

### Lista

* Pesquisa
* Editar
* Excluir

### Regra

* Alterações NÃO afetam orçamentos antigos

---

## 📊 Relatórios

### Filtros

* Nome
* Data inicial
* Data final

---

### Ações

* Ver PDF
* Compartilhar PDF
* Compartilhar texto

Opção:

* Com dados da empresa
* Sem dados da empresa

---

# 📏 Regras de Negócio

## 🔢 Cálculo

### Itens fixos

```
subtotal = soma(valorUnitario * quantidade)
```

---

### Itens percentuais

```
base = soma dos itens fixos
percentual = base * (percentual / 100)
```

---

### Total final

```
totalFinal = subtotal + percentuais - desconto
```

---

## ❌ Validações

* Não salvar sem nome do cliente
* Não permitir valor vazio
* Não permitir quantidade igual a zero
* Não permitir percentual negativo

---

## 💾 Persistência

* Salvar rascunho automaticamente
* Armazenar snapshot dos itens no momento do orçamento

---

## 🔒 Integridade

* Alterações em tipos de serviço NÃO afetam orçamentos já criados

---

# 🎨 UI / UX

## 🎨 Paleta de cores

* Fundo: `#EEF2FF` (Azul claro)
* Cards: `#FFFFFF`
* Botões principais: `#F59E0B` (Laranja suave)
* Botões secundários: `#3B82F6`
* Texto: `#1F2937`

---

## 🧱 Layout

* Uso de cards com sombra leve
* Bordas arredondadas (16px)
* Espaçamento consistente

---

## 📱 Experiência do Usuário

### Feedback visual

* Estados de clique
* Loading ao salvar

---

### Confirmações

* Exclusão de item
* Cancelamento de orçamento

---

### Autocomplete

* Sugestões ao digitar tipo de serviço

---

### Edição rápida

* Alteração inline dos itens

---

### Scroll inteligente

* Lista rolável
* Filtros fixos no topo

---

### Destaque do total

* Fonte maior
* Cor diferenciada

---

# 🚀 Funcionalidades Avançadas

* Duplicar orçamento
* Status visual (rascunho, salvo, cancelado)
* Pré-visualização de PDF
* Compartilhamento rápido

---

# 📌 Roadmap de Desenvolvimento

## Fase 1 (MVP)

* Criar orçamento
* Adicionar itens
* Salvar orçamento
* Listar orçamentos

---

## Fase 2

* Edição
* Exclusão
* Tipos de serviço
* Histórico

---

## Fase 3

* Relatórios em PDF
* Compartilhamento
* Filtros avançados

---

# ✅ Conclusão

Sistema projetado para:

* Facilidade de uso
* Reutilização de dados
* Escalabilidade
* Uso profissional no dia a dia

---
