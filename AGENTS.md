# AGENTS.md

- `.agents/` — diretório onde ficam as skills dos agentes de IA.

## Idioma e Comunicação

- Responda preferencialmente em **português (pt-BR)**, de forma objetiva e clara.
- Mantenha comentários de código, mensagens de commit e documentação consistentes com o idioma do projeto.

## Boas Práticas e Convenções

- **Fins de linha:** siga o configurado em `.gitattributes` (`LF` para arquivos PHP, HTML, CSS, JS, SQL, JSON, XML, INI, MD, YAML, `.htaccess` e `.sh`; `CRLF` apenas para `.bat`, `.cmd` e `.ps1`).
- **Arquivos ignorados:** respeite o `.gitignore` da raiz e o `system/.gitignore` antes de sugerir ou adicionar arquivos versionados.
- **Alterações mínimas:** faça mudanças focadas no escopo solicitado, evitando refatorações desnecessárias em código não relacionado.
- **Preservação de documentação:** mantenha comentários e docblocks existentes que não façam parte da alteração solicitada.
- **Segurança:** nunca versione credenciais, tokens, senhas ou arquivos de configuração local sensíveis (`.env`).

## Scripts
- Scripts e documentos em UTF-8 sem BOM (o BOM quebra a linha #!/usr/bin/env bash). Pode usar acentos e ícones nas mensagens; os de sucesso, aviso e erro já vêm das funções da biblioteca.
- Em todo script (.sh, .bat, .cmd, .ps1 ) deve ter um cabeçao informação sobre usar UTF-8 sem BOM
- final de linha sempre respeitar o arquivo .gitattributes


## Arquivos
- Não use emojis ou caracteres especiais em nomes de arquivos
