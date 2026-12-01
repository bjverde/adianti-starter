# adianti-starter

Projeto template para diversos sistemas em Adianti Framework!

## Visão Geral do Projeto

- **Projeto:** `adianti-starter` — template base para sistemas em Adianti Framework (PHP).
- **Estrutura atual:**
  - `.agents/` — diretório onde ficam as skills dos agentes de IA.
  - `system/` — diretório da aplicação Adianti (contém regras próprias em `system/.gitignore`).
  - `docs/` — documentação do projeto.
  - `tmp/` — arquivos temporários.


## Como funciona o `montar-projeto`

Os scripts `montar-projeto.ps1` (Windows) e `montar-projeto.sh` (Linux/WSL/Git Bash) montam e atualizam automaticamente as dependências do projeto:

- **`adianti-fork-template` → `system/`**: copia apenas o conteúdo da pasta `template/` do repositório.
  - Arquivos listados no `system/.gitignore` (core do framework, templates, etc.) são **atualizados**.
  - Arquivos fora do `system/.gitignore` (versionados no projeto) são **preservados** se já existirem e **copiados** caso sejam novos.
- **`skill-antigravity` → `.agents/`** *(opcional, via `-comIA` / `--comIA`)*: quando informado, remove a pasta `.agents/` anterior e baixa a versão mais recente das skills de IA.

### Parâmetros disponíveis

| Parâmetro (PowerShell) | Parâmetro (Bash) | Padrão | Descrição |
| --- | --- | --- | --- |
| `-Modo auto\|clone\|zip` | `-m, --modo auto\|clone\|zip` | `auto` | `auto` usa `git clone --depth 1` se o Git estiver instalado; caso contrário, baixa via ZIP em `tmp/`. |
| `-comIA` | `--comIA` / `--com-ia` | Desativado | Inclui e atualiza a pasta `.agents/` com as skills de IA. |

---

## Exemplos básicos de uso

### Windows 11 (PowerShell)

```powershell
# Montagem padrão (modo auto, sem .agents)
.\montar-projeto.ps1

# Incluindo/atualizando a pasta .agents (skills de IA)
.\montar-projeto.ps1 -comIA

# Forçando download via ZIP (sem usar Git)
.\montar-projeto.ps1 -Modo zip -comIA
```

> **Dica:** se a política de execução do PowerShell bloquear o script, execute:
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\montar-projeto.ps1
> ```

### Linux (Bash)

```bash
# Dar permissão de execução (apenas na primeira vez)
chmod +x ./montar-projeto.sh

# Montagem padrão (modo auto, sem .agents)
./montar-projeto.sh

# Incluindo/atualizando a pasta .agents (skills de IA)
./montar-projeto.sh --comIA

# Forçando download via ZIP (sem usar Git)
./montar-projeto.sh --modo zip --comIA
```
