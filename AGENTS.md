# AGENTS.md

Instruções e convenções para agentes de IA que atuam neste repositório (`adianti-starter`).

## Visão Geral do Projeto

- **Projeto:** `adianti-starter` — template base para sistemas em Adianti Framework (PHP).
- **Estrutura atual:**
  - `system/` — diretório da aplicação Adianti (contém regras próprias em `system/.gitignore`).
  - `docs/` — documentação do projeto.
  - `tmp/` — arquivos temporários.
  - `.agents/` — diretório onde ficam as skills dos agentes de IA.

## Idioma e Comunicação

- Responda preferencialmente em **português (pt-BR)**, de forma objetiva e clara.
- Mantenha comentários de código, mensagens de commit e documentação consistentes com o idioma do projeto.

## Boas Práticas e Convenções

- **Fins de linha:** siga o configurado em `.gitattributes` (`LF` para arquivos PHP, HTML, CSS, JS, SQL, JSON, XML, INI, MD, YAML, `.htaccess` e `.sh`; `CRLF` apenas para `.bat`, `.cmd` e `.ps1`).
- **Arquivos ignorados:** respeite o `.gitignore` da raiz e o `system/.gitignore` antes de sugerir ou adicionar arquivos versionados.
- **Alterações mínimas:** faça mudanças focadas no escopo solicitado, evitando refatorações desnecessárias em código não relacionado.
- **Preservação de documentação:** mantenha comentários e docblocks existentes que não façam parte da alteração solicitada.
- **Segurança:** nunca versione credenciais, tokens, senhas ou arquivos de configuração local sensíveis (`.ini`, `.env`, bancos `.db`/`.sqlite`).
